-- =====================================================
-- EP2 - Taller de Base de Datos 003D
-- Diego Garrido / Matias Duncker
-- 01: FUNCIONES ALMACENADAS (2)
--   1. fn_tarifa_adopcion  -> CON parametro
--   2. fn_resumen_refugio  -> SIN parametros
--
-- Ambas estan pensadas para usarse en sentencias SQL (SELECT)
-- y dentro de otros programas PL/SQL (procedimientos/packages).
-- =====================================================

SET SERVEROUTPUT ON;

-- =====================================================
-- 1. FUNCION CON PARAMETRO: tarifa de adopcion
--    Recibe el id del animal y devuelve el monto a cobrar.
--
-- Reglas de negocio (Ideas EP2):
--   1. Base segun animal: PERRO 30.000 / GATO 20.000
--   2. Se suma el 30% de lo que el refugio invirtio en atenciones
--   3. Animal de 8 anios o mas (senior): 30% de descuento
--   4. Mas de 12 meses en el refugio: 20% de descuento adicional
--   5. Tope maximo: 80.000
--
-- Uso en SQL:
--   SELECT nombre, fn_tarifa_adopcion(id_animal) FROM animales;
-- =====================================================

CREATE OR REPLACE FUNCTION fn_tarifa_adopcion (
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

  -- 4. Tarifa base segun animal
  IF v_animal = 'PERRO' THEN
    v_tarifa := 30000;
  ELSIF v_animal = 'GATO' THEN
    v_tarifa := 20000;
  ELSE
    RAISE_APPLICATION_ERROR(-20015, 'Animal no soportado: ' || v_animal);
  END IF;

  -- 5. Recuperar el 30% de lo invertido
  v_tarifa := v_tarifa + (v_costo * 0.30);

  -- 6. Descuentos
  IF v_edad >= 8 THEN
    v_tarifa := v_tarifa * 0.70;     -- animal senior: 30% de descuento
  END IF;

  IF v_meses_refugio > 12 THEN
    v_tarifa := v_tarifa * 0.80;     -- mucho tiempo esperando: 20% mas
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
END fn_tarifa_adopcion;
/

-- =====================================================
-- 2. FUNCION SIN PARAMETRO: resumen general del refugio
--    No recibe nada y devuelve un texto con indicadores
--    calculados sobre TODA la base (procesamiento masivo):
--    cantidad de animales por estado, inversion, recaudacion,
--    tiempo promedio de espera y una alerta de saturacion.
--
-- Uso en SQL:
--   SELECT fn_resumen_refugio() FROM dual;
-- Uso en otros programas PL/SQL:
--   lo llama sp_actualizar_estados_sistema y
--   pkg_salud.sp_proceso_adopciones.
-- =====================================================

CREATE OR REPLACE FUNCTION fn_resumen_refugio RETURN VARCHAR2 AS
  v_total        NUMBER := 0;
  v_disp         NUMBER := 0;
  v_trat         NUMBER := 0;
  v_recup        NUMBER := 0;
  v_adopt        NUMBER := 0;
  v_espera       NUMBER := 0;
  v_invertido    NUMBER := 0;
  v_adopc_total  NUMBER := 0;
  v_recaudado    NUMBER := 0;
  v_adopc_mes    NUMBER := 0;
  v_monto_mes    NUMBER := 0;
  v_pct_disp     NUMBER := 0;
  v_salida       VARCHAR2(4000);
BEGIN
  -- 1. Animales: totales por estado y espera promedio de los disponibles
  SELECT COUNT(*),
         NVL(SUM(CASE WHEN estado = 'DISPONIBLE'     THEN 1 ELSE 0 END), 0),
         NVL(SUM(CASE WHEN estado = 'EN_TRATAMIENTO' THEN 1 ELSE 0 END), 0),
         NVL(SUM(CASE WHEN estado = 'EN_RECUPERACION' THEN 1 ELSE 0 END), 0),
         NVL(SUM(CASE WHEN estado = 'ADOPTADO'       THEN 1 ELSE 0 END), 0),
         NVL(ROUND(AVG(CASE WHEN estado = 'DISPONIBLE'
                            THEN MONTHS_BETWEEN(SYSDATE, fecha_ingreso) END)), 0)
  INTO v_total, v_disp, v_trat, v_recup, v_adopt, v_espera
  FROM animales;

  -- 2. Cuanto ha invertido el refugio en atenciones
  SELECT NVL(SUM(precio_cobrado), 0)
  INTO v_invertido
  FROM atencion;

  -- 3. Adopciones totales y del mes en curso
  SELECT COUNT(*), NVL(SUM(monto), 0)
  INTO v_adopc_total, v_recaudado
  FROM adopcion;

  SELECT COUNT(*), NVL(SUM(monto), 0)
  INTO v_adopc_mes, v_monto_mes
  FROM adopcion
  WHERE fecha >= TRUNC(SYSDATE, 'MM');

  -- 4. Porcentaje de disponibilidad
  IF v_total > 0 THEN
    v_pct_disp := ROUND(v_disp * 100 / v_total, 1);
  END IF;

  -- 5. Armo el resumen
  v_salida := 'RESUMEN DEL REFUGIO DE ANIMALES' || CHR(10)
           || '-----------------------------------------' || CHR(10)
           || 'Animales registrados   : ' || v_total || CHR(10)
           || '  Disponibles          : ' || v_disp || ' (' || v_pct_disp || '%)' || CHR(10)
           || '  En tratamiento       : ' || v_trat || CHR(10)
           || '  En recuperacion      : ' || v_recup || CHR(10)
           || '  Adoptados            : ' || v_adopt || CHR(10)
           || 'Inversion en atenciones : $' || v_invertido || CHR(10)
           || 'Adopciones totales      : ' || v_adopc_total || ' | Recaudado: $' || v_recaudado || CHR(10)
           || 'Adopciones del mes      : ' || v_adopc_mes || ' | Monto: $' || v_monto_mes || CHR(10)
           || 'Espera promedio (disp.) : ' || v_espera || ' meses' || CHR(10)
           || '-----------------------------------------';

  -- 6. Alerta de saturacion: disponibles esperando demasiado
  IF v_espera > 12 THEN
    v_salida := v_salida || CHR(10)
             || 'ALERTA: los disponibles esperan en promedio mas de 12 meses.';
  ELSIF v_total > 0 AND v_pct_disp > 70 THEN
    v_salida := v_salida || CHR(10)
             || 'ALERTA: mas del 70% de los animales esta disponible.';
  ELSE
    v_salida := v_salida || CHR(10)
             || 'Sin alertas de saturacion.';
  END IF;

  RETURN v_salida;
END fn_resumen_refugio;
/

-- =====================================================
-- 3. DEMOSTRACION EN SENTENCIAS SQL
-- =====================================================

-- Tarifa de cada animal disponible (la funcion se llama desde el SELECT)
SELECT id_animal,
       nombre,
       animal,
       fn_tarifa_adopcion(id_animal) AS tarifa
FROM animales
WHERE estado <> 'ADOPTADO'
ORDER BY id_animal;

-- Resumen completo del refugio
SELECT fn_resumen_refugio() AS resumen
FROM dual;
