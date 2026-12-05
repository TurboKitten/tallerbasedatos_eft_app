-- =====================================================
-- EFT - Taller de Base de Datos 003D
-- Diego Garrido / Matias Duncker
-- 02: PROCEDIMIENTOS ALMACENADOS (2)
--   1. sp_registrar_adopcion          -> CON parametros
--   2. sp_actualizar_estados_sistema  -> SIN parametros
--
-- El primero se llama desde otros programas PL/SQL
-- (pkg_salud.sp_proceso_adopciones lo usa en lote).
-- El segundo procesa informacion masiva de toda la tabla animales.
-- =====================================================

SET SERVEROUTPUT ON;

-- =====================================================
-- 1. PROCEDIMIENTO CON PARAMETROS: registrar una adopcion
--    Entrada : id del animal, nombre y telefono del adoptante
--    Salida  : id de la adopcion creada
--
--   1. Valida que el animal exista y este disponible
--   2. Valida que tenga control veterinario en los ultimos 6 meses
--   3. Calcula el monto con fn_tarifa_adopcion
--   4. Inserta la adopcion (el trigger trg_actualizar_estado_adopcion
--      marca el animal como ADOPTADO, borra sus solicitudes de la
--      lista de espera y deja registro en la bitacora)
--   5. Imprime la ficha con el historial de atenciones
-- =====================================================

CREATE OR REPLACE PROCEDURE sp_registrar_adopcion (
  p_id_animal          IN  NUMBER,
  p_nombre_adoptante   IN  VARCHAR2,
  p_telefono_adoptante IN  VARCHAR2,
  p_id_adopcion        OUT NUMBER
) AS
  v_nombre     animales.nombre%TYPE;
  v_animal     animales.animal%TYPE;
  v_estado     animales.estado%TYPE;
  v_controles  NUMBER;
  v_monto      NUMBER;
  v_total      NUMBER := 0;
  v_cantidad   NUMBER := 0;
BEGIN
  -- 0. Datos basicos del adoptante
  IF p_nombre_adoptante IS NULL OR TRIM(p_nombre_adoptante) IS NULL THEN
    RAISE_APPLICATION_ERROR(-20013, 'Debe indicar el nombre del adoptante');
  END IF;

  IF p_telefono_adoptante IS NULL OR TRIM(p_telefono_adoptante) IS NULL THEN
    RAISE_APPLICATION_ERROR(-20014, 'Debe indicar el telefono del adoptante');
  END IF;

  -- El nombre debe tener entre 3 y 100 caracteres
  -- (100 es el largo de la columna adopcion.nombre_adoptante)
  IF LENGTH(TRIM(p_nombre_adoptante)) NOT BETWEEN 3 AND 100 THEN
    RAISE_APPLICATION_ERROR(-20016,
      'El nombre del adoptante debe tener entre 3 y 100 caracteres');
  END IF;

  -- El telefono debe tener exactamente 9 digitos (ej: 912345678)
  IF NOT REGEXP_LIKE(TRIM(p_telefono_adoptante), '^[0-9]{9}$') THEN
    RAISE_APPLICATION_ERROR(-20017,
      'El telefono del adoptante debe tener exactamente 9 digitos numericos');
  END IF;

  -- 1. Datos del animal
  SELECT nombre, animal, estado
  INTO v_nombre, v_animal, v_estado
  FROM animales
  WHERE id_animal = p_id_animal;

  IF v_estado = 'ADOPTADO' THEN
    RAISE_APPLICATION_ERROR(-20011, v_nombre || ' ya fue adoptado');
  END IF;

  -- 2. ¿Tiene control veterinario en los ultimos 6 meses?
  SELECT COUNT(*)
  INTO v_controles
  FROM atencion a
  JOIN tipo_cuidado t ON a.id_cuidado = t.id_cuidado
  WHERE a.id_animal = p_id_animal
    AND t.categoria = 'VETERINARIA'
    AND a.fecha >= ADD_MONTHS(SYSDATE, -6);

  IF v_controles = 0 THEN
    RAISE_APPLICATION_ERROR(-20012,
      v_nombre || ' necesita un control veterinario en los ultimos 6 meses');
  END IF;

  -- 3. Monto de la adopcion (funcion almacenada con parametros)
  v_monto := fn_tarifa_adopcion(p_id_animal);

  -- 4. Registrar adopcion
  --    (el trigger trg_actualizar_estado_adopcion cambia el estado,
  --     elimina las solicitudes de lista_espera y registra en bitacora)
  p_id_adopcion := seq_adopciones.NEXTVAL;

  INSERT INTO adopcion (id_adopcion, id_animal, nombre_adoptante,
                        telefono_adoptante, fecha, monto)
  VALUES (p_id_adopcion, p_id_animal, p_nombre_adoptante,
          p_telefono_adoptante, SYSDATE, v_monto);

  -- 5. Ficha de adopcion
  DBMS_OUTPUT.PUT_LINE('=========================================');
  DBMS_OUTPUT.PUT_LINE('FICHA DE ADOPCION N° ' || p_id_adopcion);
  DBMS_OUTPUT.PUT_LINE('=========================================');
  DBMS_OUTPUT.PUT_LINE('Animal    : ' || v_nombre || ' (' || v_animal || ')');
  DBMS_OUTPUT.PUT_LINE('Adoptante : ' || p_nombre_adoptante || ' - ' || p_telefono_adoptante);
  DBMS_OUTPUT.PUT_LINE('Fecha     : ' || TO_CHAR(SYSDATE, 'DD/MM/YYYY'));
  DBMS_OUTPUT.PUT_LINE('-----------------------------------------');
  DBMS_OUTPUT.PUT_LINE('Historial de atenciones:');

  FOR r IN (
    SELECT a.fecha,
           t.nombre                              AS cuidado,
           NVL(v.nombre, 'Personal del refugio') AS atendido_por,
           a.precio_cobrado
    FROM atencion a
    JOIN tipo_cuidado t     ON a.id_cuidado = t.id_cuidado
    LEFT JOIN veterinario v ON a.id_veterinario = v.id_veterinario
    WHERE a.id_animal = p_id_animal
    ORDER BY a.fecha, a.id_atencion
  ) LOOP
    DBMS_OUTPUT.PUT_LINE(TO_CHAR(r.fecha, 'DD/MM/YYYY') || '  ' ||
                         r.cuidado || ' - ' || r.atendido_por ||
                         ' - $' || r.precio_cobrado);
    v_total    := v_total + r.precio_cobrado;
    v_cantidad := v_cantidad + 1;
  END LOOP;

  DBMS_OUTPUT.PUT_LINE('-----------------------------------------');
  DBMS_OUTPUT.PUT_LINE('Atenciones: ' || v_cantidad ||
                       ' | Invertido por el refugio: $' || v_total);
  DBMS_OUTPUT.PUT_LINE('Tarifa de adopcion: $' || v_monto);
  DBMS_OUTPUT.PUT_LINE('=========================================');

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20010,
      'El animal ' || p_id_animal || ' no existe');
END sp_registrar_adopcion;
/

-- =====================================================
-- 2. PROCEDIMIENTO SIN PARAMETROS: actualizar estados
--    No recibe ningun parametro: recorre TODA la tabla animales
--    (procesamiento masivo) y aplica las reglas de negocio:
--
--    a) EN_RECUPERACION -> DISPONIBLE
--       si tuvo control veterinario en los ultimos 30 dias
--    b) EN_TRATAMIENTO -> EN_RECUPERACION
--       si no ha tenido atenciones en los ultimos 90 dias
--    c) DISPONIBLE: no cambia de estado, pero si no tiene
--       control veterinario en 6 meses se imprime una alerta
--
--    Al final usa fn_resumen_refugio (funcion sin parametros)
--    para mostrar el estado general del refugio.
-- =====================================================

CREATE OR REPLACE PROCEDURE sp_actualizar_estados_sistema AS
  CURSOR c_animales IS
    SELECT id_animal, nombre, estado
    FROM animales
    ORDER BY id_animal;

  v_controles  NUMBER;
  v_ultima_at  DATE;
  v_a_disp     NUMBER := 0;
  v_a_recup    NUMBER := 0;
  v_alertas    NUMBER := 0;
BEGIN
  DBMS_OUTPUT.PUT_LINE('==========================================');
  DBMS_OUTPUT.PUT_LINE('ACTUALIZACION MASIVA DE ESTADOS');
  DBMS_OUTPUT.PUT_LINE('Fecha: ' || TO_CHAR(SYSDATE, 'DD/MM/YYYY HH24:MI'));
  DBMS_OUTPUT.PUT_LINE('==========================================');

  FOR r IN c_animales LOOP

    IF r.estado = 'EN_RECUPERACION' THEN
      -- ¿Recuperado? -> control veterinario en los ultimos 30 dias
      SELECT COUNT(*)
      INTO v_controles
      FROM atencion a
      JOIN tipo_cuidado t ON a.id_cuidado = t.id_cuidado
      WHERE a.id_animal = r.id_animal
        AND t.categoria = 'VETERINARIA'
        AND a.fecha >= SYSDATE - 30;

      IF v_controles > 0 THEN
        UPDATE animales
        SET estado = 'DISPONIBLE'
        WHERE id_animal = r.id_animal;

        v_a_disp := v_a_disp + 1;
        DBMS_OUTPUT.PUT_LINE('  [' || r.id_animal || '] ' || r.nombre ||
                             ': EN_RECUPERACION -> DISPONIBLE' ||
                             ' (control veterinario reciente)');
      END IF;

    ELSIF r.estado = 'EN_TRATAMIENTO' THEN
      -- ¿Sin atenciones en 90 dias? -> pasa a recuperacion
      SELECT MAX(fecha)
      INTO v_ultima_at
      FROM atencion
      WHERE id_animal = r.id_animal;

      IF v_ultima_at IS NULL OR v_ultima_at < SYSDATE - 90 THEN
        UPDATE animales
        SET estado = 'EN_RECUPERACION'
        WHERE id_animal = r.id_animal;

        v_a_recup := v_a_recup + 1;
        DBMS_OUTPUT.PUT_LINE('  [' || r.id_animal || '] ' || r.nombre ||
                             ': EN_TRATAMIENTO -> EN_RECUPERACION' ||
                             ' (sin atenciones en 90 dias)');
      END IF;

    ELSIF r.estado = 'DISPONIBLE' THEN
      -- Solo alerta: sin control veterinario en los ultimos 6 meses
      SELECT COUNT(*)
      INTO v_controles
      FROM atencion a
      JOIN tipo_cuidado t ON a.id_cuidado = t.id_cuidado
      WHERE a.id_animal = r.id_animal
        AND t.categoria = 'VETERINARIA'
        AND a.fecha >= ADD_MONTHS(SYSDATE, -6);

      IF v_controles = 0 THEN
        v_alertas := v_alertas + 1;
        DBMS_OUTPUT.PUT_LINE('  [' || r.id_animal || '] ' || r.nombre ||
                             ': ALERTA - sin control veterinario en 6 meses');
      END IF;
    END IF;

  END LOOP;

  DBMS_OUTPUT.PUT_LINE('------------------------------------------');
  DBMS_OUTPUT.PUT_LINE('Pasaron a DISPONIBLE       : ' || v_a_disp);
  DBMS_OUTPUT.PUT_LINE('Pasaron a EN_RECUPERACION  : ' || v_a_recup);
  DBMS_OUTPUT.PUT_LINE('Alertas de control         : ' || v_alertas);
  DBMS_OUTPUT.PUT_LINE('------------------------------------------');

  -- Funcion sin parametros usada dentro de otro programa PL/SQL
  DBMS_OUTPUT.PUT_LINE(fn_resumen_refugio());
END sp_actualizar_estados_sistema;
/
