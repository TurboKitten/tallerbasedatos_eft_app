-- =====================================================
-- EP2 - Adaptacion de "Packages EP1 ...sql"
-- Original: pkg_refugio (sobre gato / cuidado)
-- Adaptado: pkg_atenciones (sobre animales / atencion / tipo_cuidado)
--
-- Cambios:
--   - gato            -> animales       (id_gato -> id_animal)
--   - cuidado         -> atencion
--   - p_tipo_cuidado  -> p_id_cuidado   (en EP2 el cuidado es una tabla)
--   - p_rut_empleado  -> p_id_veterinario: el veterinario que atiende
--     se guarda de verdad en atencion.id_veterinario (antes no se podia
--     enlazar EMPLEADO con veterinario y se insertaba NULL).
--   - Se restaura el constructor privado fn_precio_cuidado original de la
--     EP1: el precio se lee del catalogo tipo_cuidado.precio_cuidado y se
--     copia a atencion.precio_cobrado.
--   - El veterinario se valida con el constructor privado fn_veterinario_existe.
-- El nombre pkg_atenciones quedo libre porque el package de la pauta
-- (03_packages_EP2.sql) ahora se llama pkg_salud: los dos no chocan.
-- Requiere: animales, atencion, tipo_cuidado, veterinario, seq_atencion.
-- =====================================================

SET SERVEROUTPUT ON;

CREATE OR REPLACE PACKAGE pkg_atenciones AS

  PROCEDURE registrar_cuidado (
    p_id_animal       IN NUMBER,
    p_id_veterinario  IN NUMBER,
    p_id_cuidado      IN NUMBER,
    p_observaciones   IN VARCHAR2
  );

  FUNCTION cantidad_cuidados (p_id_animal IN NUMBER)
  RETURN NUMBER;

END pkg_atenciones;
/

CREATE OR REPLACE PACKAGE BODY pkg_atenciones AS

  -- Privada: lee el precio de catalogo del tipo de cuidado.
  FUNCTION fn_precio_cuidado (p_id_cuidado IN NUMBER) RETURN NUMBER IS
    v_precio tipo_cuidado.precio_cuidado%TYPE;
  BEGIN
    SELECT precio_cuidado INTO v_precio
    FROM tipo_cuidado
    WHERE id_cuidado = p_id_cuidado;

    RETURN v_precio;

  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20021,
        'El tipo de cuidado ' || p_id_cuidado || ' no existe');
  END fn_precio_cuidado;

  -- Privada: valida que el veterinario exista y este ACTIVO.
  FUNCTION fn_veterinario_existe (p_id_veterinario IN NUMBER) RETURN VARCHAR2 IS
    v_nombre veterinario.nombre%TYPE;
    v_estado veterinario.estado%TYPE;
  BEGIN
    SELECT nombre, estado INTO v_nombre, v_estado
    FROM veterinario
    WHERE id_veterinario = p_id_veterinario;

    IF v_estado <> 'ACTIVO' THEN
      RAISE_APPLICATION_ERROR(-20022,
        'El veterinario ' || p_id_veterinario || ' no esta activo');
    END IF;

    RETURN v_nombre;

  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20023,
        'El veterinario ' || p_id_veterinario || ' no existe');
  END fn_veterinario_existe;

  PROCEDURE registrar_cuidado (
    p_id_animal       IN NUMBER,
    p_id_veterinario  IN NUMBER,
    p_id_cuidado      IN NUMBER,
    p_observaciones   IN VARCHAR2
  )
  IS
    v_precio          tipo_cuidado.precio_cuidado%TYPE;
    v_nombre_vet      veterinario.nombre%TYPE;
  BEGIN
    -- 1. Validar el veterinario (constructor privado)
    v_nombre_vet := fn_veterinario_existe(p_id_veterinario);

    -- 2. Precio de catalogo del cuidado (constructor privado)
    v_precio := fn_precio_cuidado(p_id_cuidado);

    -- 3. Registrar la atencion, guardando quien la atendio
    INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario,
                          fecha, precio_cobrado, observaciones)
    VALUES (seq_atencion.NEXTVAL, p_id_animal, p_id_cuidado, p_id_veterinario,
            SYSDATE, v_precio, p_observaciones);

    DBMS_OUTPUT.PUT_LINE('Cuidado registrado por ' || v_nombre_vet ||
                         ' ($' || v_precio || ').');

  END registrar_cuidado;

  FUNCTION cantidad_cuidados (p_id_animal IN NUMBER)
  RETURN NUMBER
  IS
    v_cantidad NUMBER;
  BEGIN
    SELECT COUNT(*)
    INTO v_cantidad
    FROM atencion
    WHERE id_animal = p_id_animal;

    RETURN v_cantidad;
  END cantidad_cuidados;

END pkg_atenciones;
/

-- Prueba
SELECT id_animal, nombre,
       pkg_atenciones.cantidad_cuidados(id_animal) AS cuidados
FROM animales
ORDER BY id_animal;

DECLARE
BEGIN
  pkg_atenciones.registrar_cuidado(2, 1, 1, 'Control de rutina');
  COMMIT;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('ERROR: ' || SQLERRM);
END;
/

-- Ver que la atencion quedo con su veterinario (ya no NULL)
SELECT a.id_atencion, a.id_animal, v.nombre AS veterinario,
       a.precio_cobrado, a.observaciones
FROM atencion a
JOIN veterinario v ON a.id_veterinario = v.id_veterinario
WHERE a.id_animal = 2
ORDER BY a.id_atencion;
