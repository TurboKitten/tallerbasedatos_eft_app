-- =====================================================
-- EFT - Taller de Base de Datos 003D
-- Diego Garrido / Matias Duncker
-- 05: PRUEBAS
-- Ejecutar en este orden (o usar ejecutar_todo_EFT.sql):
--   00 -> 01 -> 02 -> 03 -> 04 -> 05
-- Los bloques con errores esperados capturan la excepcion
-- para que el script siga ejecutandose.
-- =====================================================

SET SERVEROUTPUT ON;

-- =====================================================
-- 1. FUNCIONES
-- =====================================================

-- 1.1 Funcion CON parametro usada en sentencia SQL
-- Esperado: Firulais (PERRO, 9 anios, 14 meses en refugio, $80.000 en atenciones)
--   base 30.000 + 30% = 54.000 -> senior 30% = 37.800 -> 14 meses 20% = 30.240
SELECT id_animal, nombre, animal,
       fn_tarifa_adopcion(id_animal) AS tarifa
FROM animales
WHERE estado <> 'ADOPTADO'
ORDER BY id_animal;

-- Esperado: Firulais = 30240 | Catrina = 24500 | Rocky = 34500
SELECT fn_tarifa_adopcion(1) AS firulais FROM dual;
SELECT fn_tarifa_adopcion(2) AS catrina FROM dual;
SELECT fn_tarifa_adopcion(8) AS rocky   FROM dual;

-- 1.2 Funcion SIN parametro usada en sentencia SQL
SELECT fn_resumen_refugio() AS resumen FROM dual;

-- =====================================================
-- 2. PROCEDIMIENTO CON PARAMETROS: adopcion de Firulais
-- =====================================================

DECLARE
  v_id NUMBER;
BEGIN
  DBMS_OUTPUT.PUT_LINE('--- Adopcion de Firulais (id 1) ---');
  -- esperado: tarifa 30240 y ficha con 3 atenciones
  sp_registrar_adopcion(1, 'Juan Perez', '912345678', v_id);
  COMMIT;
  DBMS_OUTPUT.PUT_LINE('Adopcion creada con id ' || v_id);
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('ERROR: ' || SQLERRM);
END;
/

-- 2.1 El trigger AFTER INSERT actualizo animales, bitacora y lista_espera
SELECT id_animal, nombre, estado FROM animales WHERE id_animal = 1;
-- esperado: estado ADOPTADO

SELECT * FROM bitacora ORDER BY id_bitacora;
-- esperado: 1 registro con detalle de la adopcion

SELECT COUNT(*) AS solicitudes_restantes FROM lista_espera;
-- esperado: 2 (las 2 de Firulais fueron eliminadas por el trigger)

-- 2.2 Errores del procedimiento (bloques que capturan el error)
DECLARE
  v_id NUMBER;
BEGIN
  sp_registrar_adopcion(4, 'Pedro Rojas', '933333333', v_id);  -- Nala ya adoptada
EXCEPTION
  WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE('Esperado: ' || SQLERRM);
END;
/
-- esperado: -20011 Nala ya fue adoptado

DECLARE
  v_id NUMBER;
BEGIN
  sp_registrar_adopcion(7, 'Rosa Leon', '944444444', v_id);    -- Max sin control
EXCEPTION
  WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE('Esperado: ' || SQLERRM);
END;
/
-- esperado: -20012 Max necesita un control veterinario en los ultimos 6 meses

DECLARE
  v_id NUMBER;
BEGIN
  sp_registrar_adopcion(999, 'Fantasma', '955555555', v_id);   -- no existe
EXCEPTION
  WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE('Esperado: ' || SQLERRM);
END;
/
-- esperado: -20010 El animal 999 no existe

DECLARE
  v_id NUMBER;
BEGIN
  sp_registrar_adopcion(2, 'Al', '912345678', v_id);   -- nombre muy corto
EXCEPTION
  WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE('Esperado: ' || SQLERRM);
END;
/
-- esperado: -20016 El nombre del adoptante debe tener entre 3 y 100 caracteres

DECLARE
  v_id NUMBER;
BEGIN
  sp_registrar_adopcion(2, 'Raul Soto', '9123', v_id);   -- telefono con 4 digitos
EXCEPTION
  WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE('Esperado: ' || SQLERRM);
END;
/
-- esperado: -20017 El telefono del adoptante debe tener exactamente 9 digitos numericos

-- =====================================================
-- 3. PROCEDIMIENTO SIN PARAMETROS: actualizacion masiva
-- =====================================================

BEGIN
  sp_actualizar_estados_sistema;
END;
/
-- Esperado:
--   Rocco (5)    EN_RECUPERACION -> DISPONIBLE (control hace 10 dias)
--   Bella (6)    EN_TRATAMIENTO  -> EN_RECUPERACION (sin atenciones en 90 dias)
--   Simba (3)    se mantiene EN_TRATAMIENTO (tuvo atencion hace 5 dias)
--   Resumen: 1 paso a DISPONIBLE, 1 a EN_RECUPERACION
--   Alertas de control pendiente: Max (7) y Lola (9)

SELECT id_animal, nombre, animal, edad, estado
FROM animales
ORDER BY id_animal;

-- =====================================================
-- 4. PACKAGE pkg_compras
-- =====================================================

DECLARE
  v_id NUMBER;
BEGIN
  DBMS_OUTPUT.PUT_LINE('--- Crear compra de alimentos ---');
  pkg_compras.sp_crear_compra('Patitas Felices', v_id);   -- fecha = SYSDATE

  pkg_compras.sp_agregar_alimento(v_id, 1, 4);   -- 4 Dog Chow  x 15.000 = 60.000
  pkg_compras.sp_agregar_alimento(v_id, 2, 2);   -- 2 Whiskas   x 12.000 = 24.000
  pkg_compras.sp_agregar_alimento(v_id, 3, 10);  -- 10 Cat Chow x 13.000 = 130.000
  COMMIT;
  DBMS_OUTPUT.PUT_LINE('Compra creada con id ' || v_id);
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('ERROR: ' || SQLERRM);
END;
/

-- 4.1 El trigger trg_total_compra mantuvo el total actualizado
SELECT id_compra, fecha, refugio, total FROM compras ORDER BY id_compra;
-- esperado: total = 214000 (60.000 + 24.000 + 130.000)

-- 4.2 Funcion PUBLICA del package usada en sentencia SQL
SELECT pkg_compras.fn_gasto_refugio('Patitas Felices', TO_CHAR(SYSDATE,'YYYY-MM'))
       AS gasto_mes_actual
FROM dual;
-- esperado: 214000

-- 4.3 Lineas de la compra (precio de lista del catalogo alimentos)
SELECT d.id_alimento, a.nombre, d.cantidad, d.precio_unitario,
       d.cantidad * d.precio_unitario AS subtotal
FROM detalle_compra d
JOIN alimentos a ON d.id_alimento = a.id_alimento
WHERE d.id_compra = (SELECT MAX(id_compra) FROM compras)
ORDER BY d.id_alimento;
-- esperado: Dog Chow 4 x 15.000 = 60.000
--           Whiskas  2 x 12.000 = 24.000
--           Cat Chow 10 x 13.000 = 130.000

-- 4.4 Errores del package
DECLARE
  v_id NUMBER;
BEGIN
  pkg_compras.sp_crear_compra('Patitas Felices', v_id);
  pkg_compras.sp_agregar_alimento(v_id, 1, 0);   -- cantidad invalida
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('Esperado: ' || SQLERRM);
END;
/
-- esperado: -20001 La cantidad debe ser mayor a 0

DECLARE
  v_id NUMBER;
BEGIN
  pkg_compras.sp_crear_compra('Patitas Felices', v_id);
  pkg_compras.sp_agregar_alimento(v_id, 99, 3);  -- alimento inexistente
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('Esperado: ' || SQLERRM);
END;
/
-- esperado: -20002 El alimento 99 no existe

-- =====================================================
-- 5. TRIGGERS: UPDATE y DELETE sobre detalle_compra
-- =====================================================

-- Tomamos la compra creada en el paso 4.2 (la que tiene total 214000)
DECLARE
  v_id  NUMBER;
  v_tot NUMBER;
BEGIN
  SELECT id_compra INTO v_id
  FROM compras
  WHERE total = 214000;

  -- 5.1 UPDATE por fila: el package acumula 1 unidad mas de Dog Chow.
  --     El alimento pasa de 4 a 5 unidades al precio de lista 15.000.
  --     El trigger resta 60.000 y suma 75.000.
  pkg_compras.sp_agregar_alimento(v_id, 1, 1);
  COMMIT;

  SELECT total INTO v_tot FROM compras WHERE id_compra = v_id;
  DBMS_OUTPUT.PUT_LINE('Total tras UPDATE del trigger: ' || v_tot);
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('ERROR: ' || SQLERRM);
END;
/
-- esperado: 229000

-- 5.2 DELETE por fila: eliminar la linea de Whiskas resta 24.000
DECLARE
  v_id  NUMBER;
  v_tot NUMBER;
BEGIN
  SELECT id_compra INTO v_id
  FROM compras
  WHERE total = 229000;

  DELETE FROM detalle_compra
  WHERE id_compra = v_id
    AND id_alimento = 2;

  COMMIT;

  SELECT total INTO v_tot FROM compras WHERE id_compra = v_id;
  DBMS_OUTPUT.PUT_LINE('Total tras DELETE del trigger: ' || v_tot);
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('ERROR: ' || SQLERRM);
END;
/
-- esperado: 205000

-- Estado final de la compra tras el UPDATE y el DELETE
SELECT d.id_alimento, a.nombre, d.cantidad, d.precio_unitario,
       d.cantidad * d.precio_unitario AS subtotal
FROM detalle_compra d
JOIN alimentos a ON d.id_alimento = a.id_alimento
WHERE d.id_compra = (SELECT MAX(id_compra) FROM compras)
ORDER BY d.id_alimento;
-- esperado: Dog Chow 5 x 15.000 = 75.000
--           Cat Chow 10 x 13.000 = 130.000   -> total 205.000

-- =====================================================
-- 6. PACKAGE pkg_salud
-- =====================================================

-- 6.1 Reporte masivo de controles pendientes (PUBLICO)
BEGIN
  pkg_salud.sp_controles_pendientes;
END;
/
-- esperado: Bella (6), Max (7) y Lola (9) -> 3 pendientes

-- 6.2 Registrar atencion y cambio de estado
--     El precio se toma del catalogo tipo_cuidado (15.000 para Control
--     veterinario, 20.000 para Vacunacion).
--     Simba esta EN_TRATAMIENTO: al recibir control veterinario pasa
--     a EN_RECUPERACION via el constructor privado sp_marcar_en_recuperacion
BEGIN
  pkg_salud.sp_registrar_atencion(3, 1, 1);  -- Simba, control
  COMMIT;
END;
/
SELECT id_animal, nombre, estado FROM animales WHERE id_animal = 3;
-- esperado: EN_RECUPERACION

-- Lola recibe una vacunacion
BEGIN
  pkg_salud.sp_registrar_atencion(9, 2, 1);
  COMMIT;
END;
/

-- 6.3 Errores del package
BEGIN
  pkg_salud.sp_registrar_atencion(9, 2, 3);   -- vet 3 INACTIVO
EXCEPTION
  WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE('Esperado: ' || SQLERRM);
END;
/
-- esperado: -20022 El veterinario 3 no esta activo

BEGIN
  pkg_salud.sp_registrar_atencion(2, 99, 1);  -- cuidado inexistente
EXCEPTION
  WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE('Esperado: ' || SQLERRM);
END;
/
-- esperado: -20021 El tipo de cuidado 99 no existe

BEGIN
  pkg_salud.sp_registrar_atencion(999, 1, 1); -- animal inexistente
EXCEPTION
  WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE('Esperado: ' || SQLERRM);
END;
/
-- esperado: -20010 El animal 999 no existe

BEGIN
  pkg_salud.sp_registrar_atencion(4, 1, 1);   -- Nala adoptada
EXCEPTION
  WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE('Esperado: ' || SQLERRM);
END;
/
-- esperado: -20023 Nala ya fue adoptado y no puede recibir atenciones

-- 6.3b Atencion realizada por un empleado (sin veterinario)
--      Camila Soto (12345678) hace la limpieza de Simba
BEGIN
  pkg_salud.sp_registrar_atencion(3, 4, NULL, 12345678);
  COMMIT;
END;
/
SELECT id_atencion, id_animal, id_cuidado, id_veterinario, rut_empleado
FROM atencion
WHERE id_animal = 3
ORDER BY id_atencion;
-- esperado: la ultima atencion de Simba con rut_empleado 12345678

BEGIN
  pkg_salud.sp_registrar_atencion(3, 4, NULL, NULL);  -- sin responsable
EXCEPTION
  WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE('Esperado: ' || SQLERRM);
END;
/
-- esperado: -20024 La atencion debe tener un veterinario o un empleado responsable

BEGIN
  pkg_salud.sp_registrar_atencion(3, 4, NULL, 99999999);  -- empleado inexistente
EXCEPTION
  WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE('Esperado: ' || SQLERRM);
END;
/
-- esperado: -20025 El empleado 99999999 no existe

-- 6.4 Funcion PUBLICA del package usada en sentencia SQL
SELECT nombre,
       TO_CHAR(pkg_salud.fn_ultima_atencion(id_animal), 'DD/MM/YYYY') AS ultima_atencion
FROM animales
ORDER BY id_animal;

-- 6.5 Proceso en lote: llama al procedimiento almacenado
--     sp_registrar_adopcion por cada solicitud de lista_espera.
--     Sobran: Rocky (8, se adopta) y Max (7, sin control -> error controlado)
BEGIN
  pkg_salud.sp_proceso_adopciones;
  COMMIT;
END;
/
SELECT id_animal, nombre, estado FROM animales WHERE id_animal = 8;
-- esperado: Rocky ADOPTADO

SELECT COUNT(*) AS solicitudes_restantes FROM lista_espera;
-- esperado: 1 (la de Max, que no pudo procesarse)

SELECT id_animal, nombre_adoptante, telefono_adoptante, monto
FROM adopcion ORDER BY id_adopcion;
-- esperado: 4 adopciones (2 historicas + Firulais 30.240 + Rocky 34.500)

-- =====================================================
-- 7. TRIGGERS: validacion BEFORE y bloqueo a nivel de SENTENCIA
-- =====================================================

-- 7.1 BEFORE UPDATE POR FILA: no se puede revertir una adopcion
BEGIN
  UPDATE animales
  SET estado = 'DISPONIBLE'
  WHERE id_animal = 1;   -- Firulais fue adoptado
EXCEPTION
  WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE('Esperado: ' || SQLERRM);
END;
/
-- esperado: -20040 El animal 1 ya fue adoptado: no se puede volver a poner en DISPONIBLE

-- 7.2 BEFORE DELETE A NIVEL DE SENTENCIA: bloquea el borrado de adopciones
BEGIN
  DELETE FROM adopcion WHERE id_adopcion = 1;
EXCEPTION
  WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE('Esperado: ' || SQLERRM);
END;
/
-- esperado: -20042 Las adopciones no pueden eliminarse: son informacion historica

-- =====================================================
-- 8. ESTADO FINAL DE LA BASE
-- =====================================================

SELECT id_animal, nombre, animal, sexo, edad, estado
FROM animales
ORDER BY id_animal;

SELECT fn_resumen_refugio() AS resumen_final FROM dual;
