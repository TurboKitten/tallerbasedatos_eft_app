-- =====================================================
-- EP2 - Adaptacion de "fn_gasto_veterinario_especie funcion sin parametros.sql"
-- Original: fn_gasto_veterinario_especie
-- Adaptado: fn_gasto_veterinario_especie_ep2
--
-- La funcion ya usaba las tablas EP2 (atencion, animales, tipo_cuidado),
-- por lo que solo se renombra y se corrigen las PRUEBAS:
--   - La secuencia correcta es seq_atencion (el original usaba seq_atenciones).
--   - El INSERT del original tenia 6 valores para 7 columnas; aqui se
--     usa la lista de columnas completa.
--   - especie -> animal e id_mascota -> id_animal (esquema animales).
-- =====================================================

SET SERVEROUTPUT ON;

CREATE OR REPLACE FUNCTION fn_gasto_veterinario_especie_ep2
RETURN VARCHAR2 AS

  v_desde  DATE := ADD_MONTHS(SYSDATE, -1);
  v_hasta  DATE := SYSDATE;

  CURSOR c_gastos IS
    SELECT m.animal,
           COUNT(*)                      AS atenciones,
           COUNT(DISTINCT a.id_animal)   AS animales,
           SUM(NVL(a.precio_cobrado, 0)) AS gasto
    FROM atencion a
    JOIN animales m     ON a.id_animal = m.id_animal
    JOIN tipo_cuidado t ON a.id_cuidado = t.id_cuidado
    WHERE t.categoria = 'VETERINARIA'
      AND a.fecha >= v_desde
      AND a.fecha <= v_hasta
    GROUP BY m.animal;

  v_gasto_perros  NUMBER := 0;
  v_gasto_gatos   NUMBER := 0;
  v_aten_perros   NUMBER := 0;
  v_aten_gatos    NUMBER := 0;
  v_anim_perros   NUMBER := 0;
  v_anim_gatos    NUMBER := 0;
  v_total         NUMBER;
  v_pct_perros    NUMBER := 0;
  v_pct_gatos     NUMBER := 0;
  v_prom_perros   NUMBER := 0;
  v_prom_gatos    NUMBER := 0;
  v_conclusion    VARCHAR2(100);
BEGIN
  FOR r IN c_gastos LOOP
    IF r.animal = 'PERRO' THEN
      v_gasto_perros := r.gasto;
      v_aten_perros  := r.atenciones;
      v_anim_perros  := r.animales;
    ELSIF r.animal = 'GATO' THEN
      v_gasto_gatos := r.gasto;
      v_aten_gatos  := r.atenciones;
      v_anim_gatos  := r.animales;
    END IF;
  END LOOP;

  v_total := v_gasto_perros + v_gasto_gatos;

  IF v_total = 0 THEN
    RETURN 'No hay gastos veterinarios entre ' ||
           TO_CHAR(v_desde, 'DD/MM/YYYY') || ' y ' ||
           TO_CHAR(v_hasta, 'DD/MM/YYYY');
  END IF;

  v_pct_perros := ROUND(v_gasto_perros * 100 / v_total, 2);
  v_pct_gatos  := ROUND(v_gasto_gatos  * 100 / v_total, 2);

  IF v_anim_perros > 0 THEN
    v_prom_perros := ROUND(v_gasto_perros / v_anim_perros);
  END IF;

  IF v_anim_gatos > 0 THEN
    v_prom_gatos := ROUND(v_gasto_gatos / v_anim_gatos);
  END IF;

  v_conclusion := CASE
                    WHEN v_gasto_perros > v_gasto_gatos THEN 'Los perros generan mayor gasto veterinario'
                    WHEN v_gasto_gatos > v_gasto_perros THEN 'Los gatos generan mayor gasto veterinario'
                    ELSE 'Perros y gatos generan el mismo gasto veterinario'
                  END;

  RETURN 'PERIODO: ' || TO_CHAR(v_desde, 'DD/MM/YYYY') || ' al ' ||
         TO_CHAR(v_hasta, 'DD/MM/YYYY') || CHR(10) ||
         'PERROS: $' || v_gasto_perros || ' en ' || v_aten_perros ||
         ' atenciones (' || v_anim_perros || ' animales, promedio $' ||
         v_prom_perros || ') - ' || v_pct_perros || '%' || CHR(10) ||
         'GATOS: $'  || v_gasto_gatos  || ' en ' || v_aten_gatos  ||
         ' atenciones (' || v_anim_gatos  || ' animales, promedio $' ||
         v_prom_gatos  || ') - ' || v_pct_gatos  || '%' || CHR(10) ||
         'TOTAL: $' || v_total || ' - ' || v_conclusion;
END fn_gasto_veterinario_especie_ep2;
/

-- =====================================================
-- PRUEBAS
-- =====================================================

-- Atenciones veterinarias recientes para que el ultimo mes tenga datos
-- (el precio sale del catalogo tipo_cuidado, igual que en el resto del codigo)
INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario,
                      fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 1, 1, 1, SYSDATE - 5,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 1),
        'Control');

INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario,
                      fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 2, 1, 1, SYSDATE - 3,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 1),
        'Vacuna');
COMMIT;

SELECT fn_gasto_veterinario_especie_ep2 AS resumen FROM dual;

BEGIN
  DBMS_OUTPUT.PUT_LINE(fn_gasto_veterinario_especie_ep2);
END;
/
