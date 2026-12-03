-- =====================================================
-- EP2 - Adaptacion de "pkg_compras_trigger.sql"
-- Original: trg_total_compra / pkg_compras
-- Adaptado: trg_total_compra_ep2 / pkg_compras_ep2
--
-- El original ya usaba las tablas EP2 (alimentos, compras,
-- detalle_compra) y la secuencia seq_compras, por lo que solo se
-- renombran los objetos para no chocar con los de 03/04.
-- Se deja la misma estructura simple del pkg_compras de la EP2:
-- crear compra, agregar alimento y consultar el gasto del refugio.
-- =====================================================

SET SERVEROUTPUT ON;

-- =====================================================
-- 1. TRIGGER: mantiene actualizado compras.total
-- =====================================================

CREATE OR REPLACE TRIGGER trg_total_compra_ep2
AFTER INSERT OR UPDATE OR DELETE ON detalle_compra
FOR EACH ROW
BEGIN
  IF INSERTING THEN
    UPDATE compras
    SET total = NVL(total, 0) + (:NEW.cantidad * :NEW.precio_unitario)
    WHERE id_compra = :NEW.id_compra;

  ELSIF DELETING THEN
    UPDATE compras
    SET total = NVL(total, 0) - (:OLD.cantidad * :OLD.precio_unitario)
    WHERE id_compra = :OLD.id_compra;

  ELSIF UPDATING THEN
    UPDATE compras
    SET total = NVL(total, 0) - (:OLD.cantidad * :OLD.precio_unitario)
    WHERE id_compra = :OLD.id_compra;

    UPDATE compras
    SET total = NVL(total, 0) + (:NEW.cantidad * :NEW.precio_unitario)
    WHERE id_compra = :NEW.id_compra;
  END IF;
END;
/

-- =====================================================
-- 2. PACKAGE: especificacion
-- =====================================================

CREATE OR REPLACE PACKAGE pkg_compras_ep2 AS

  PROCEDURE sp_crear_compra (
    p_refugio    IN  VARCHAR2,
    p_id_compra  OUT NUMBER,
    p_fecha      IN  DATE DEFAULT SYSDATE
  );

  PROCEDURE sp_agregar_alimento (
    p_id_compra    IN NUMBER,
    p_id_alimento  IN NUMBER,
    p_cantidad     IN NUMBER
  );

  FUNCTION fn_gasto_refugio (
    p_refugio  IN VARCHAR2,
    p_mes      IN VARCHAR2      -- 'YYYY-MM'
  ) RETURN NUMBER;

END pkg_compras_ep2;
/

-- =====================================================
-- 3. PACKAGE: cuerpo
-- =====================================================

CREATE OR REPLACE PACKAGE BODY pkg_compras_ep2 AS

  -- Crea el encabezado de la compra y devuelve su id
  PROCEDURE sp_crear_compra (
    p_refugio    IN  VARCHAR2,
    p_id_compra  OUT NUMBER,
    p_fecha      IN  DATE DEFAULT SYSDATE
  ) AS
  BEGIN
    p_id_compra := seq_compras.NEXTVAL;

    INSERT INTO compras (id_compra, fecha, refugio, total)
    VALUES (p_id_compra, p_fecha, p_refugio, 0);
  END sp_crear_compra;


  -- Agrega un alimento a la compra (el trigger actualiza el total)
  PROCEDURE sp_agregar_alimento (
    p_id_compra    IN NUMBER,
    p_id_alimento  IN NUMBER,
    p_cantidad     IN NUMBER
  ) AS
    v_precio  alimentos.precio%TYPE;
    v_existe  NUMBER;
  BEGIN
    -- 1. Validar cantidad
    IF p_cantidad <= 0 THEN
      RAISE_APPLICATION_ERROR(-20001, 'La cantidad debe ser mayor a 0');
    END IF;

    -- 2. Buscar el precio actual del alimento
    SELECT precio INTO v_precio
    FROM alimentos
    WHERE id_alimento = p_id_alimento;

    -- 3. Ya esta este alimento en la compra?
    SELECT COUNT(*) INTO v_existe
    FROM detalle_compra
    WHERE id_compra = p_id_compra
      AND id_alimento = p_id_alimento;

    -- 4. Si ya esta, sumo cantidad; si no, lo inserto
    IF v_existe > 0 THEN
      UPDATE detalle_compra
      SET cantidad = cantidad + p_cantidad
      WHERE id_compra = p_id_compra
        AND id_alimento = p_id_alimento;
    ELSE
      INSERT INTO detalle_compra (id_compra, id_alimento, cantidad, precio_unitario)
      VALUES (p_id_compra, p_id_alimento, p_cantidad, v_precio);
    END IF;

  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20002,
        'El alimento ' || p_id_alimento || ' no existe');
  END sp_agregar_alimento;


  -- Devuelve cuanto gasto un refugio en un mes
  FUNCTION fn_gasto_refugio (
    p_refugio  IN VARCHAR2,
    p_mes      IN VARCHAR2
  ) RETURN NUMBER AS
    v_gasto NUMBER;
  BEGIN
    SELECT NVL(SUM(total), 0) INTO v_gasto
    FROM compras
    WHERE refugio = p_refugio
      AND TO_CHAR(fecha, 'YYYY-MM') = p_mes;

    RETURN v_gasto;
  END fn_gasto_refugio;

END pkg_compras_ep2;
/

-- =====================================================
-- 4. PRUEBAS
-- =====================================================

DECLARE
  v_id NUMBER;
BEGIN
  pkg_compras_ep2.sp_crear_compra('Refugio Central', v_id);
  pkg_compras_ep2.sp_agregar_alimento(v_id, 1, 4);   -- 4 Dog Chow x 15.000
  pkg_compras_ep2.sp_agregar_alimento(v_id, 2, 2);   -- 2 Whiskas  x 12.000
  COMMIT;
  DBMS_OUTPUT.PUT_LINE('Compra creada con id ' || v_id);
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('ERROR: ' || SQLERRM);
END;
/

-- Verificar que el trigger calculo el total
-- esperado: 60.000 + 24.000 = 84.000
SELECT id_compra, fecha, refugio, total FROM compras ORDER BY id_compra;

-- Lineas de la compra
SELECT d.id_alimento, a.nombre, d.cantidad, d.precio_unitario,
       d.cantidad * d.precio_unitario AS subtotal
FROM detalle_compra d
JOIN alimentos a ON d.id_alimento = a.id_alimento
WHERE d.id_compra = (SELECT MAX(id_compra) FROM compras)
ORDER BY d.id_alimento;

-- Gasto del mes actual (funcion PUBLICA del package)
SELECT pkg_compras_ep2.fn_gasto_refugio('Refugio Central',
         TO_CHAR(SYSDATE, 'YYYY-MM')) AS gasto_mes
FROM dual;
