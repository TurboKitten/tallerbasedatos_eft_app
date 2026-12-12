--funcion con parametros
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
  --datos del animal
  SELECT animal, estado, edad, fecha_ingreso
  INTO v_animal, v_estado, v_edad, v_ingreso
  FROM animales
  WHERE id_animal = p_id_animal;

  IF v_estado = 'ADOPTADO' THEN
    RAISE_APPLICATION_ERROR(-20011,
      'El animal ' || p_id_animal || ' ya fue adoptado');
  END IF;

  --cuanto ha invertido el refugio en el
  SELECT NVL(SUM(precio_cobrado), 0)
  INTO v_costo
  FROM atencion
  WHERE id_animal = p_id_animal;

  --meses que lleva en el refugio
  v_meses_refugio := MONTHS_BETWEEN(SYSDATE, v_ingreso);

  --tarifa base segun animal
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
  --v_tarifa * 0.70 es lo mismo que hacerle 30% de descuento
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

--funcion sin parametros
CREATE OR REPLACE FUNCTION fn_resumen_refugio RETURN VARCHAR2 AS
  v_total        NUMBER := 0;
  v_disponible         NUMBER := 0;
  v_tratamiento         NUMBER := 0;
  v_recuperacion        NUMBER := 0;
  v_adoptado        NUMBER := 0;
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
  INTO v_total, v_disponible, v_tratamiento, v_recuperacion, v_adoptado, v_espera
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
  --que porcentaje de los animales esta disponible para adopcion
  IF v_total > 0 THEN
    v_pct_disp := ROUND(v_disponible * 100 / v_total, 1);
  END IF;

  -- 5. Armo el resumen
  v_salida := 'RESUMEN DEL REFUGIO DE ANIMALES' || CHR(10)
           || '-----------------------------------------' || CHR(10)
           || ' Animales registrados   : ' || v_total || CHR(10)
           || '  Disponibles          : ' || v_disponible || ' (' || v_pct_disp || '%)' || CHR(10)
           || '  En tratamiento       : ' || v_tratamiento || CHR(10)
           || '  En recuperacion      : ' || v_recuperacion || CHR(10)
           || '  Adoptados            : ' || v_adoptado || CHR(10)
           || ' Inversion en atenciones : $' || v_invertido || CHR(10)
           || ' Adopciones totales      : ' || v_adopc_total || ' | Recaudado: $' || v_recaudado || CHR(10)
           || ' Adopciones del mes      : ' || v_adopc_mes || ' | Monto: $' || v_monto_mes || CHR(10)
           || ' Espera promedio (disp.) : ' || v_espera || ' meses' || CHR(10)
           || '-----------------------------------------';

  -- 6. Alerta de saturacion: disponibles esperando demasiado
  IF v_espera > 12 THEN
    v_salida := v_salida || CHR(10)
             || 'ALERTA: los disponibles esperan en promedio mas de 12 meses.';
  ELSIF v_total > 0 AND v_pct_disp > 70 THEN
    v_salida := v_salida || CHR(10)
             || 'ALERTA: mas del 70% de los animales esta disponible.';
  ELSE
  --ningun animal se ha quedado mas de 12 meses y menos del 70% esta disponible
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
