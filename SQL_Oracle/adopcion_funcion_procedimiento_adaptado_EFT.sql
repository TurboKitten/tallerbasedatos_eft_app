-- =====================================================
-- EFT - Adaptacion de "adopcion_funcion_procedimiento.sql"
-- Original: fn_tarifa_adopcion / sp_registrar_adopcion
-- Adaptado: fn_tarifa_adopcion_eft / sp_registrar_adopcion_eft
--
-- Cambios respecto al original (para que calce con las tablas EFT):
--   1. Descuento senior alineado con la pauta EFT: 30% (antes 50%).
--   2. Se reemplaza el CASE por IF/ELSIF y se VALIDA el animal
--      (antes cualquier animal != PERRO pagaba como GATO).
--   3. Se trabaja sobre la tabla animales: especie -> animal,
--      fecha_nacimiento -> edad y rut_adoptante -> telefono_adoptante.
--   4. Los objetos llevan sufijo _eft para no chocar con los de 01/02.
--
-- Requiere: animales, atencion, tipo_cuidado, veterinario, adopcion,
--           seq_adopciones, seq_atencion.
-- =====================================================

SET SERVEROUTPUT ON;

-- =====================================================
-- 1. FUNCION: tarifa de adopcion
-- =====================================================

CREATE OR REPLACE FUNCTION fn_tarifa_adopcion_eft (
  p_id_animal  IN NUMBER
) RETURN NUMBER AS
  v_animal         animales.animal%TYPE;
  v_estado         animales.estado%TYPE;
  v_edad           animales.edad%TYPE;
  v_ingreso        animales.fecha_ingreso%TYPE;
  v_costo          NUMBER;
  v_meses_refugio  NUMBER;
  v_tarifa         NUMBER;
  c_tope           CONSTANT NUMBER := 80000;
BEGIN
  -- 1. Datos del animal
  SELECT animal, estado, edad, fecha_ingreso
  INTO v_animal, v_estado, v_edad, v_ingreso
  FROM animales
  WHERE id_animal = p_id_animal;

  IF v_estado = 'ADOPTADO' THEN
    RAISE_APPLICATION_ERROR(-20011,
      'El animal ' || p_id_animal || ' ya fue adoptado');
  END IF;

  -- 2. Cuanto ha invertido el refugio en el
  SELECT NVL(SUM(precio_cobrado), 0)
  INTO v_costo
  FROM atencion
  WHERE id_animal = p_id_animal;

  -- 3. Meses que lleva en el refugio
  v_meses_refugio := MONTHS_BETWEEN(SYSDATE, v_ingreso);

  -- 4. Tarifa base segun animal (con validacion explicita)
  IF v_animal = 'PERRO' THEN
    v_tarifa := 30000;
  ELSIF v_animal = 'GATO' THEN
    v_tarifa := 20000;
  ELSE
    RAISE_APPLICATION_ERROR(-20013,
      'Animal no soportado: ' || v_animal);
  END IF;

  -- 5. Recuperar el 30% de lo invertido
  v_tarifa := v_tarifa + (v_costo * 0.30);

  -- 6. Descuentos (senior 30% segun pauta EFT)
  IF v_edad >= 8 THEN
    v_tarifa := v_tarifa * 0.70;
  END IF;

  IF v_meses_refugio > 12 THEN
    v_tarifa := v_tarifa * 0.80;
  END IF;

  -- 7. Tope maximo
  IF v_tarifa > c_tope THEN
    v_tarifa := c_tope;
  END IF;

  RETURN ROUND(v_tarifa);

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20010,
      'El animal ' || p_id_animal || ' no existe');
END fn_tarifa_adopcion_eft;
/

-- =====================================================
-- 2. PROCEDIMIENTO: registrar adopcion
-- =====================================================

CREATE OR REPLACE PROCEDURE sp_registrar_adopcion_eft (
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
  -- 1. Datos del animal
  SELECT nombre, animal, estado
  INTO v_nombre, v_animal, v_estado
  FROM animales
  WHERE id_animal = p_id_animal;

  IF v_estado = 'ADOPTADO' THEN
    RAISE_APPLICATION_ERROR(-20011,
      v_nombre || ' ya fue adoptado');
  END IF;

  -- 2. Control veterinario en los ultimos 6 meses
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

  -- 3. Monto de la adopcion
  v_monto := fn_tarifa_adopcion_eft(p_id_animal);

  -- 4. Registrar adopcion (el trigger marca el animal como ADOPTADO)
  p_id_adopcion := seq_adopciones.NEXTVAL;

  INSERT INTO adopcion (id_adopcion, id_animal, nombre_adoptante,
                        telefono_adoptante, fecha, monto)
  VALUES (p_id_adopcion, p_id_animal, p_nombre_adoptante,
          p_telefono_adoptante, SYSDATE, v_monto);

  -- 5. Ficha de adopcion
  DBMS_OUTPUT.PUT_LINE('=========================================');
  DBMS_OUTPUT.PUT_LINE('FICHA DE ADOPCION N. ' || p_id_adopcion);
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
END sp_registrar_adopcion_eft;
/

-- =====================================================
-- 3. PRUEBAS (seguras: no rompen si ya se corrio el resto)
-- =====================================================

-- Tarifas de los animales que aun no estan adoptados
SELECT id_animal, nombre, animal,
       fn_tarifa_adopcion_eft(id_animal) AS tarifa
FROM animales
WHERE estado <> 'ADOPTADO'
ORDER BY id_animal;

-- Registrar adopcion del animal 2 (Catrina)
DECLARE
  v_id NUMBER;
BEGIN
  sp_registrar_adopcion_eft(2, 'Juan Perez', '912345678', v_id);
  COMMIT;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('ERROR (esperado si el animal ya fue adoptado): ' || SQLERRM);
END;
/
