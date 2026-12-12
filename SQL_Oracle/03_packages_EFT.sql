-- =====================================================
-- EFT - Taller de Base de Datos 003D
-- Diego Garrido / Matias Duncker
-- 03: PACKAGES (2)
--   1. pkg_compras    -> gestion de compras de alimentos
--   2. pkg_salud      -> salud/atenciones y adopciones en lote
--
-- pkg_compras se mantiene lo mas simple posible: crear la compra,
-- agregar alimento y consultar el gasto del refugio. El precio
-- unitario siempre sale del catalogo alimentos.
--
-- pkg_salud expone constructores PUBLICOS (en la especificacion)
-- y constructores PRIVADOS (solo en el cuerpo), que no pueden ser
-- llamados desde fuera del package.
-- Ninguno de sus constructores se repite con las funciones o
-- procedimientos almacenados "sueltos" de la EFT.
-- =====================================================

SET SERVEROUTPUT ON;

-- =====================================================
-- 1. PACKAGE pkg_compras - ESPECIFICACION (publicos)
-- =====================================================

CREATE OR REPLACE PACKAGE pkg_compras AS

  -- PUBLICO: crea el encabezado de una compra del refugio
  PROCEDURE sp_crear_compra (
    p_id_compra  OUT NUMBER,
    p_fecha      IN  DATE DEFAULT SYSDATE
  );

  -- PUBLICO: agrega (o acumula) un alimento en la compra
  PROCEDURE sp_agregar_alimento (
    p_id_compra    IN NUMBER,
    p_id_alimento  IN NUMBER,
    p_cantidad     IN NUMBER
  );

  -- PUBLICO: gasto total del refugio en un mes ('YYYY-MM')
  FUNCTION fn_gasto_refugio (
    p_mes  IN VARCHAR2
  ) RETURN NUMBER;

END pkg_compras;
/

-- =====================================================
-- 1b. PACKAGE pkg_compras - CUERPO
-- =====================================================

CREATE OR REPLACE PACKAGE BODY pkg_compras AS

  -- ---------------------------------------------------
  -- CONSTANTE PRIVADA: el unico refugio del sistema.
  -- Todas las compras se registran a su nombre.
  -- ---------------------------------------------------
  c_refugio CONSTANT compras.refugio%TYPE := 'Refugio Central';

  -- ---------------------------------------------------
  -- PUBLICO: crea el encabezado de la compra
  -- ---------------------------------------------------
  PROCEDURE sp_crear_compra (
    p_id_compra  OUT NUMBER,
    p_fecha      IN  DATE DEFAULT SYSDATE
  ) AS
  BEGIN
    p_id_compra := seq_compras.NEXTVAL;

    INSERT INTO compras (id_compra, fecha, refugio, total)
    VALUES (p_id_compra, p_fecha, c_refugio, 0);
  END sp_crear_compra;

  -- ---------------------------------------------------
  -- PUBLICO: agrega un alimento a la compra
  -- El precio unitario es el de la tabla alimentos y el
  -- trigger trg_total_compra mantiene el total de la compra.
  -- ---------------------------------------------------
  PROCEDURE sp_agregar_alimento (
    p_id_compra    IN NUMBER,
    p_id_alimento  IN NUMBER,
    p_cantidad     IN NUMBER
  ) AS
    v_precio   alimentos.precio%TYPE;
    v_existe   NUMBER;
  BEGIN
    -- 1. Validar cantidad
    IF p_cantidad <= 0 THEN
      RAISE_APPLICATION_ERROR(-20001, 'La cantidad debe ser mayor a 0');
    END IF;

    -- 2. Precio de lista del alimento
    SELECT precio
    INTO v_precio
    FROM alimentos
    WHERE id_alimento = p_id_alimento;

    -- 3. ¿Ya esta este alimento en la compra?
    SELECT COUNT(*)
    INTO v_existe
    FROM detalle_compra
    WHERE id_compra = p_id_compra
      AND id_alimento = p_id_alimento;

    -- 4. Si ya esta, acumulo la cantidad; si no, inserto la linea
    IF v_existe > 0 THEN
      UPDATE detalle_compra
      SET cantidad = cantidad + p_cantidad
      WHERE id_compra = p_id_compra
        AND id_alimento = p_id_alimento;
    ELSE
      INSERT INTO detalle_compra (id_compra, id_alimento, cantidad, precio_unitario)
      VALUES (p_id_compra, p_id_alimento, p_cantidad, v_precio);
    END IF;

    DBMS_OUTPUT.PUT_LINE('  Agregado: ' || p_cantidad || ' x alimento ' ||
                         p_id_alimento || ' a $' || v_precio || ' c/u');

  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20002,
        'El alimento ' || p_id_alimento || ' no existe');
  END sp_agregar_alimento;

  -- ---------------------------------------------------
  -- PUBLICO: gasto total del refugio en un mes
  -- (se puede usar desde sentencias SQL)
  -- ---------------------------------------------------
  FUNCTION fn_gasto_refugio (
    p_mes  IN VARCHAR2
  ) RETURN NUMBER AS
    v_gasto NUMBER;
  BEGIN
    SELECT NVL(SUM(total), 0)
    INTO v_gasto
    FROM compras
    WHERE TO_CHAR(fecha, 'YYYY-MM') = p_mes;

    RETURN v_gasto;
  END fn_gasto_refugio;

END pkg_compras;
/

-- =====================================================
-- 2. PACKAGE pkg_salud - ESPECIFICACION (publicos)
-- =====================================================

CREATE OR REPLACE PACKAGE pkg_salud AS

  -- PUBLICO: registra una atencion validando veterinario, empleado y cuidado
  -- (el precio se toma del catalogo tipo_cuidado)
  -- p_rut_empleado es opcional: si no se envia, queda NULL
  PROCEDURE sp_registrar_atencion (
    p_id_animal       IN NUMBER,
    p_id_cuidado      IN NUMBER,
    p_id_veterinario  IN NUMBER,
    p_rut_empleado    IN NUMBER DEFAULT NULL
  );

  -- PUBLICO: fecha de la ultima atencion de un animal
  FUNCTION fn_ultima_atencion (
    p_id_animal IN NUMBER
  ) RETURN DATE;

  -- PUBLICO: lista masiva de animales sin control veterinario en 6 meses
  PROCEDURE sp_controles_pendientes;

  -- PUBLICO: procesa en lote la lista de espera
  -- (usa el procedimiento almacenado sp_registrar_adopcion)
  PROCEDURE sp_proceso_adopciones;

END pkg_salud;
/

-- =====================================================
-- 2b. PACKAGE pkg_salud - CUERPO (publicos + privados)
-- =====================================================

CREATE OR REPLACE PACKAGE BODY pkg_salud AS

  -- ---------------------------------------------------
  -- CONSTRUCTOR PRIVADO: ¿el veterinario existe y esta activo?
  -- Si el id viene NULL, se considera personal del refugio (TRUE).
  -- ---------------------------------------------------
  FUNCTION fn_veterinario_activo (
    p_id_veterinario IN NUMBER
  ) RETURN BOOLEAN AS
    v_estado veterinario.estado%TYPE;
  BEGIN
    IF p_id_veterinario IS NULL THEN
      RETURN TRUE;   -- atencion hecha por personal del refugio
    END IF;

    SELECT estado
    INTO v_estado
    FROM veterinario
    WHERE id_veterinario = p_id_veterinario;

    RETURN v_estado = 'ACTIVO';

  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20020,
        'El veterinario ' || p_id_veterinario || ' no existe');
  END fn_veterinario_activo;

  -- ---------------------------------------------------
  -- CONSTRUCTOR PRIVADO: precio de la atencion.
  -- Valida que el tipo de cuidado exista y devuelve su
  -- precio de catalogo, que es el que se copia a
  -- atencion.precio_cobrado.
  -- ---------------------------------------------------
  FUNCTION fn_precio_atencion (
    p_id_cuidado IN NUMBER
  ) RETURN NUMBER AS
    v_precio tipo_cuidado.precio_cuidado%TYPE;
  BEGIN
    SELECT precio_cuidado
    INTO v_precio
    FROM tipo_cuidado
    WHERE id_cuidado = p_id_cuidado;

    RETURN v_precio;

  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20021,
        'El tipo de cuidado ' || p_id_cuidado || ' no existe');
  END fn_precio_atencion;

  -- ---------------------------------------------------
  -- CONSTRUCTOR PRIVADO: ¿el empleado existe?
  -- Usa COUNT(*) para no lanzar NO_DATA_FOUND, que en
  -- sp_registrar_atencion significa "el animal no existe".
  -- ---------------------------------------------------
  FUNCTION fn_empleado_existe (
    p_rut_empleado IN NUMBER
  ) RETURN BOOLEAN AS
    v_existe NUMBER;
  BEGIN
    SELECT COUNT(*)
    INTO v_existe
    FROM empleado
    WHERE rut_empleado = p_rut_empleado;

    RETURN v_existe > 0;
  END fn_empleado_existe;

  -- ---------------------------------------------------
  -- CONSTRUCTOR PRIVADO: si la ultima atencion fue un
  -- control veterinario y el animal esta EN_TRATAMIENTO,
  -- lo marca EN_RECUPERACION.
  -- ---------------------------------------------------
  PROCEDURE sp_marcar_en_recuperacion (
    p_id_animal IN NUMBER
  ) AS
    v_estado      animales.estado%TYPE;
    v_ult_control DATE;
  BEGIN
    SELECT estado
    INTO v_estado
    FROM animales
    WHERE id_animal = p_id_animal;

    IF v_estado <> 'EN_TRATAMIENTO' THEN
      RETURN;   -- solo aplica a animales en tratamiento
    END IF;

    SELECT MAX(a.fecha)
    INTO v_ult_control
    FROM atencion a
    JOIN tipo_cuidado t ON a.id_cuidado = t.id_cuidado
    WHERE a.id_animal = p_id_animal
      AND t.categoria = 'VETERINARIA';

    IF v_ult_control IS NOT NULL THEN
      UPDATE animales
      SET estado = 'EN_RECUPERACION'
      WHERE id_animal = p_id_animal;

      DBMS_OUTPUT.PUT_LINE('  Estado actualizado a EN_RECUPERACION (ultimo control: '
                           || TO_CHAR(v_ult_control, 'DD/MM/YYYY') || ')');
    END IF;
  END sp_marcar_en_recuperacion;

  -- ---------------------------------------------------
  -- PUBLICO: registrar una atencion
  -- ---------------------------------------------------
  PROCEDURE sp_registrar_atencion (
    p_id_animal       IN NUMBER,
    p_id_cuidado      IN NUMBER,
    p_id_veterinario  IN NUMBER,
    p_rut_empleado    IN NUMBER DEFAULT NULL
  ) AS
    v_nombre      animales.nombre%TYPE;
    v_estado      animales.estado%TYPE;
    v_categoria   tipo_cuidado.categoria%TYPE;
    v_activo      BOOLEAN;
    v_precio      NUMBER;
    v_id          NUMBER;
  BEGIN
    -- 1. El animal existe y no esta adoptado
    SELECT nombre, estado
    INTO v_nombre, v_estado
    FROM animales
    WHERE id_animal = p_id_animal;

    IF v_estado = 'ADOPTADO' THEN
      RAISE_APPLICATION_ERROR(-20023,
        v_nombre || ' ya fue adoptado y no puede recibir atenciones');
    END IF;

    -- 2. Validar veterinario (constructor privado)
    v_activo := fn_veterinario_activo(p_id_veterinario);
    IF NOT v_activo THEN
      RAISE_APPLICATION_ERROR(-20022,
        'El veterinario ' || p_id_veterinario || ' no esta activo');
    END IF;

    -- 3. Validar responsable y empleado (constructor privado)
    --    Debe haber al menos un veterinario o un empleado
    IF p_id_veterinario IS NULL AND p_rut_empleado IS NULL THEN
      RAISE_APPLICATION_ERROR(-20024,
        'La atencion debe tener un veterinario o un empleado responsable');
    END IF;

    IF p_rut_empleado IS NOT NULL AND NOT fn_empleado_existe(p_rut_empleado) THEN
      RAISE_APPLICATION_ERROR(-20025,
        'El empleado ' || p_rut_empleado || ' no existe');
    END IF;

    -- 4. Precio de catalogo del cuidado (constructor privado)
    v_precio := fn_precio_atencion(p_id_cuidado);

    -- 5. Categoria del cuidado
    SELECT categoria
    INTO v_categoria
    FROM tipo_cuidado
    WHERE id_cuidado = p_id_cuidado;

    -- 6. Registrar la atencion
    v_id := seq_atencion.NEXTVAL;

    INSERT INTO atencion (id_atencion, id_animal, id_cuidado,
                          id_veterinario, rut_empleado, fecha, precio_cobrado, observaciones)
    VALUES (v_id, p_id_animal, p_id_cuidado, p_id_veterinario,
            p_rut_empleado, SYSDATE, v_precio, 'Registrada via pkg_salud');

    -- 7. Si es atencion veterinaria, evaluar cambio de estado
    --    (constructor privado)
    IF v_categoria = 'VETERINARIA' THEN
      sp_marcar_en_recuperacion(p_id_animal);
    END IF;

    DBMS_OUTPUT.PUT_LINE('Atencion N° ' || v_id || ' registrada: ' ||
                         v_nombre || ' - cuidado ' || p_id_cuidado ||
                         ' - $' || v_precio);

  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20010,
        'El animal ' || p_id_animal || ' no existe');
  END sp_registrar_atencion;

  -- ---------------------------------------------------
  -- PUBLICO: fecha de la ultima atencion (usable en SQL)
  -- ---------------------------------------------------
  FUNCTION fn_ultima_atencion (
    p_id_animal IN NUMBER
  ) RETURN DATE AS
    v_fecha DATE;
  BEGIN
    SELECT MAX(fecha)
    INTO v_fecha
    FROM atencion
    WHERE id_animal = p_id_animal;

    RETURN v_fecha;
  END fn_ultima_atencion;

  -- ---------------------------------------------------
  -- PUBLICO: reporte masivo de controles pendientes
  -- ---------------------------------------------------
  PROCEDURE sp_controles_pendientes AS
    v_total NUMBER := 0;
  BEGIN
    DBMS_OUTPUT.PUT_LINE('==========================================');
    DBMS_OUTPUT.PUT_LINE('ANIMALES SIN CONTROL VETERINARIO EN 6 MESES');
    DBMS_OUTPUT.PUT_LINE('==========================================');

    FOR r IN (
      SELECT m.id_animal,
             m.nombre,
             m.animal,
             m.estado,
             MAX(CASE WHEN t.categoria = 'VETERINARIA' THEN a.fecha END)
               AS ultimo_control
      FROM animales m
      LEFT JOIN atencion a     ON a.id_animal = m.id_animal
      LEFT JOIN tipo_cuidado t ON a.id_cuidado = t.id_cuidado
      WHERE m.estado <> 'ADOPTADO'
      GROUP BY m.id_animal, m.nombre, m.animal, m.estado
      HAVING MAX(CASE WHEN t.categoria = 'VETERINARIA' THEN a.fecha END) IS NULL
          OR MAX(CASE WHEN t.categoria = 'VETERINARIA' THEN a.fecha END)
             < ADD_MONTHS(SYSDATE, -6)
      ORDER BY m.id_animal
    ) LOOP
      v_total := v_total + 1;
      DBMS_OUTPUT.PUT_LINE('  [' || r.id_animal || '] ' || r.nombre ||
                           ' (' || r.animal || ') - ' || r.estado ||
                           ' - ultimo control: ' ||
                           NVL(TO_CHAR(r.ultimo_control, 'DD/MM/YYYY'), 'NUNCA'));
    END LOOP;

    DBMS_OUTPUT.PUT_LINE('------------------------------------------');
    DBMS_OUTPUT.PUT_LINE('Total animales pendientes: ' || v_total);
  END sp_controles_pendientes;

  -- ---------------------------------------------------
  -- PUBLICO: procesa en lote la lista de espera
  -- Recorre todas las solicitudes y llama al procedimiento
  -- almacenado sp_registrar_adopcion por cada una.
  -- Si una falla, revierte solo esa solicitud y sigue.
  -- ---------------------------------------------------
  PROCEDURE sp_proceso_adopciones AS
    v_id      NUMBER;
    v_estado  animales.estado%TYPE;
    v_ok      NUMBER := 0;
    v_err     NUMBER := 0;
  BEGIN
    DBMS_OUTPUT.PUT_LINE('==========================================');
    DBMS_OUTPUT.PUT_LINE('PROCESO DE ADOPCIONES - LISTA DE ESPERA');
    DBMS_OUTPUT.PUT_LINE('==========================================');

    FOR r IN (
      SELECT s.id_solicitud, s.id_animal,
             s.nombre_solicitante, s.telefono_solicitante
      FROM lista_espera s
      ORDER BY s.fecha_solicitud, s.id_solicitud
    ) LOOP
      BEGIN
        SAVEPOINT sp_una_adopcion;

        SELECT estado
        INTO v_estado
        FROM animales
        WHERE id_animal = r.id_animal;

        IF v_estado <> 'DISPONIBLE' THEN
          RAISE_APPLICATION_ERROR(-20030,
            'El animal ' || r.id_animal || ' no esta disponible');
        END IF;

        sp_registrar_adopcion(r.id_animal,
                              r.nombre_solicitante,
                              r.telefono_solicitante,
                              v_id);
        v_ok := v_ok + 1;

      EXCEPTION
        WHEN OTHERS THEN
          ROLLBACK TO sp_una_adopcion;
          v_err := v_err + 1;
          DBMS_OUTPUT.PUT_LINE('  Solicitud ' || r.id_solicitud ||
                               ' no procesada: ' || SQLERRM);
      END;
    END LOOP;

    DBMS_OUTPUT.PUT_LINE('------------------------------------------');
    DBMS_OUTPUT.PUT_LINE('Adoptados: ' || v_ok || ' | Rechazadas: ' || v_err);
    DBMS_OUTPUT.PUT_LINE('------------------------------------------');

    -- Funcion sin parametros usada dentro de otro programa PL/SQL
    DBMS_OUTPUT.PUT_LINE(fn_resumen_refugio());
  END sp_proceso_adopciones;

END pkg_salud;
/
