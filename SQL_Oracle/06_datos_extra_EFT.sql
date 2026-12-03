-- =====================================================
-- EFT - Taller de Base de Datos 003D
-- Diego Garrido / Matias Duncker
-- 06: DATOS EXTRA
--
-- Deja TODAS las tablas con AL MENOS 10 registros.
-- Se ejecuta AL FINAL (despues de 05_pruebas_EFT.sql) para no
-- alterar los valores esperados de las pruebas.
-- NO elimina ni modifica los datos existentes.
-- =====================================================

SET SERVEROUTPUT ON;

-- =====================================================
-- 1. EMPLEADO (+6 => 10)
-- =====================================================
INSERT INTO EMPLEADO (rut_empleado, nombre, apellido, telefono)
VALUES (56789012, 'Claudia', 'Rojas', '956789012');

INSERT INTO EMPLEADO (rut_empleado, nombre, apellido, telefono)
VALUES (67890123, 'Francisco', 'Diaz', '967890123');

INSERT INTO EMPLEADO (rut_empleado, nombre, apellido, telefono)
VALUES (78901234, 'Valentina', 'Munoz', '978901234');

INSERT INTO EMPLEADO (rut_empleado, nombre, apellido, telefono)
VALUES (89012345, 'Ignacio', 'Castro', '989012345');

INSERT INTO EMPLEADO (rut_empleado, nombre, apellido, telefono)
VALUES (90123456, 'Camila', 'Herrera', '990123456');

INSERT INTO EMPLEADO (rut_empleado, nombre, apellido, telefono)
VALUES (11111111, 'Jorge', 'Silva', '911111111');

-- =====================================================
-- 2. ANIMALES (+6 => 16)
-- =====================================================
INSERT INTO animales (id_animal, nombre, animal, sexo, edad, fecha_ingreso, estado)
VALUES (seq_animal.NEXTVAL, 'Luna',   'GATO',  'F', 1, SYSDATE - 40, 'DISPONIBLE');

INSERT INTO animales (id_animal, nombre, animal, sexo, edad, fecha_ingreso, estado)
VALUES (seq_animal.NEXTVAL, 'Thor',   'PERRO', 'M', 2, SYSDATE - 55, 'DISPONIBLE');

INSERT INTO animales (id_animal, nombre, animal, sexo, edad, fecha_ingreso, estado)
VALUES (seq_animal.NEXTVAL, 'Milo',   'GATO',  'M', 0, SYSDATE - 25, 'DISPONIBLE');

INSERT INTO animales (id_animal, nombre, animal, sexo, edad, fecha_ingreso, estado)
VALUES (seq_animal.NEXTVAL, 'Kira',   'PERRO', 'F', 4, SYSDATE - 80, 'DISPONIBLE');

INSERT INTO animales (id_animal, nombre, animal, sexo, edad, fecha_ingreso, estado)
VALUES (seq_animal.NEXTVAL, 'Simona', 'GATO',  'F', 1, SYSDATE - 35, 'DISPONIBLE');

INSERT INTO animales (id_animal, nombre, animal, sexo, edad, fecha_ingreso, estado)
VALUES (seq_animal.NEXTVAL, 'Rex',    'PERRO', 'M', 3, SYSDATE - 65, 'DISPONIBLE');

-- =====================================================
-- 3. VETERINARIO (+7 => 10)
-- =====================================================
INSERT INTO veterinario (id_veterinario, nombre, especialidad, telefono, estado)
VALUES (seq_veterinario.NEXTVAL, 'Jorge Silva',      'Cirugia',          '911111111', 'ACTIVO');

INSERT INTO veterinario (id_veterinario, nombre, especialidad, telefono, estado)
VALUES (seq_veterinario.NEXTVAL, 'Paula Vargas',     'Dermatologia',     '922222222', 'ACTIVO');

INSERT INTO veterinario (id_veterinario, nombre, especialidad, telefono, estado)
VALUES (seq_veterinario.NEXTVAL, 'Ricardo Fuentes',  'Medicina Interna', '933333333', 'ACTIVO');

INSERT INTO veterinario (id_veterinario, nombre, especialidad, telefono, estado)
VALUES (seq_veterinario.NEXTVAL, 'Daniela Ortiz',    'Odontologia',      '944444444', 'ACTIVO');

INSERT INTO veterinario (id_veterinario, nombre, especialidad, telefono, estado)
VALUES (seq_veterinario.NEXTVAL, 'Sebastian Lagos',  'Felinos',          '955555555', 'ACTIVO');

INSERT INTO veterinario (id_veterinario, nombre, especialidad, telefono, estado)
VALUES (seq_veterinario.NEXTVAL, 'Carolina Pino',    'Caninos',          '966666666', 'INACTIVO');

INSERT INTO veterinario (id_veterinario, nombre, especialidad, telefono, estado)
VALUES (seq_veterinario.NEXTVAL, 'Matias Bravo',     'Traumatologia',    '977777777', 'ACTIVO');

-- =====================================================
-- 4. TIPO_CUIDADO (+5 => 10)
--     Cada cuidado tiene su precio de catalogo.
-- =====================================================
INSERT INTO tipo_cuidado (id_cuidado, nombre, categoria, precio_cuidado)
VALUES (seq_tipo_cuidado.NEXTVAL, 'Desparasitacion', 'VETERINARIA',  18000);

INSERT INTO tipo_cuidado (id_cuidado, nombre, categoria, precio_cuidado)
VALUES (seq_tipo_cuidado.NEXTVAL, 'Esterilizacion',  'VETERINARIA',  60000);

INSERT INTO tipo_cuidado (id_cuidado, nombre, categoria, precio_cuidado)
VALUES (seq_tipo_cuidado.NEXTVAL, 'Bano medicado',   'HIGIENE',      12000);

INSERT INTO tipo_cuidado (id_cuidado, nombre, categoria, precio_cuidado)
VALUES (seq_tipo_cuidado.NEXTVAL, 'Corte de unas',   'HIGIENE',       6000);

INSERT INTO tipo_cuidado (id_cuidado, nombre, categoria, precio_cuidado)
VALUES (seq_tipo_cuidado.NEXTVAL, 'Dieta especial',  'ALIMENTACION', 14000);

-- =====================================================
-- 5. ALIMENTOS (+6 => 10)
-- =====================================================
INSERT INTO alimentos (id_alimento, nombre, precio)
VALUES (seq_alimentos.NEXTVAL, 'Royal Canin',   22000);

INSERT INTO alimentos (id_alimento, nombre, precio)
VALUES (seq_alimentos.NEXTVAL, 'Hills Science', 24000);

INSERT INTO alimentos (id_alimento, nombre, precio)
VALUES (seq_alimentos.NEXTVAL, 'Pedigree',      14000);

INSERT INTO alimentos (id_alimento, nombre, precio)
VALUES (seq_alimentos.NEXTVAL, 'Purina ONE',    16000);

INSERT INTO alimentos (id_alimento, nombre, precio)
VALUES (seq_alimentos.NEXTVAL, 'Sheba',          1500);

INSERT INTO alimentos (id_alimento, nombre, precio)
VALUES (seq_alimentos.NEXTVAL, 'Felix',          1500);

-- =====================================================
-- 6. COMPRAS (+9 => 10)  ids 101..109 para no chocar
-- =====================================================
INSERT INTO compras (id_compra, fecha, refugio, total)
VALUES (101, ADD_MONTHS(SYSDATE, -6), 'Refugio Central', 0);

INSERT INTO compras (id_compra, fecha, refugio, total)
VALUES (102, ADD_MONTHS(SYSDATE, -5), 'Refugio Central', 0);

INSERT INTO compras (id_compra, fecha, refugio, total)
VALUES (103, ADD_MONTHS(SYSDATE, -4), 'Refugio Central', 0);

INSERT INTO compras (id_compra, fecha, refugio, total)
VALUES (104, ADD_MONTHS(SYSDATE, -3), 'Refugio Central', 0);

INSERT INTO compras (id_compra, fecha, refugio, total)
VALUES (105, ADD_MONTHS(SYSDATE, -2), 'Refugio Central', 0);

INSERT INTO compras (id_compra, fecha, refugio, total)
VALUES (106, ADD_MONTHS(SYSDATE, -2), 'Refugio Central', 0);

INSERT INTO compras (id_compra, fecha, refugio, total)
VALUES (107, ADD_MONTHS(SYSDATE, -1), 'Refugio Central', 0);

INSERT INTO compras (id_compra, fecha, refugio, total)
VALUES (108, ADD_MONTHS(SYSDATE, -1), 'Refugio Central', 0);

INSERT INTO compras (id_compra, fecha, refugio, total)
VALUES (109, ADD_MONTHS(SYSDATE, -1), 'Refugio Central', 0);

-- =====================================================
-- 7. DETALLE_COMPRA (+10 => 12)
--    El trigger trg_total_compra recalcula compras.total
-- =====================================================
INSERT INTO detalle_compra (id_compra, id_alimento, cantidad, precio_unitario)
VALUES (101, 1, 5, 15000);

INSERT INTO detalle_compra (id_compra, id_alimento, cantidad, precio_unitario)
VALUES (101, 2, 3, 12000);

INSERT INTO detalle_compra (id_compra, id_alimento, cantidad, precio_unitario)
VALUES (102, 3, 10, 13000);

INSERT INTO detalle_compra (id_compra, id_alimento, cantidad, precio_unitario)
VALUES (102, 4, 2, 18000);

INSERT INTO detalle_compra (id_compra, id_alimento, cantidad, precio_unitario)
VALUES (103, 5, 20, 22000);

INSERT INTO detalle_compra (id_compra, id_alimento, cantidad, precio_unitario)
VALUES (103, 6, 15, 24000);

INSERT INTO detalle_compra (id_compra, id_alimento, cantidad, precio_unitario)
VALUES (104, 7, 50, 14000);

INSERT INTO detalle_compra (id_compra, id_alimento, cantidad, precio_unitario)
VALUES (105, 8, 30, 16000);

INSERT INTO detalle_compra (id_compra, id_alimento, cantidad, precio_unitario)
VALUES (106, 9, 40, 1500);

INSERT INTO detalle_compra (id_compra, id_alimento, cantidad, precio_unitario)
VALUES (107, 10, 25, 1500);

-- =====================================================
-- 8. ATENCION (+3 => 12)
--    El precio se toma del catalogo tipo_cuidado.
-- =====================================================
INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 11, 1, 1, ADD_MONTHS(SYSDATE, -3),
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 1),
        'Control historico');

INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 12, 6, 2, ADD_MONTHS(SYSDATE, -4),
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 6),
        'Desparasitacion');

INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 13, 4, NULL, ADD_MONTHS(SYSDATE, -5),
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 4),
        'Limpieza');

-- =====================================================
-- 9. ADOPCION (+6 => 10)
--     Animales 11..16. El trigger pone el animal en ADOPTADO.
-- =====================================================
INSERT INTO adopcion (id_adopcion, id_animal, nombre_adoptante, telefono_adoptante, fecha, monto)
VALUES (seq_adopciones.NEXTVAL, 11, 'Luis Morales',  '922111222', ADD_MONTHS(SYSDATE, -2), 34500);

INSERT INTO adopcion (id_adopcion, id_animal, nombre_adoptante, telefono_adoptante, fecha, monto)
VALUES (seq_adopciones.NEXTVAL, 12, 'Andrea Silva',  '933444555', ADD_MONTHS(SYSDATE, -2), 20000);

INSERT INTO adopcion (id_adopcion, id_animal, nombre_adoptante, telefono_adoptante, fecha, monto)
VALUES (seq_adopciones.NEXTVAL, 13, 'Beatriz Lagos', '944555666', ADD_MONTHS(SYSDATE, -1), 23000);

INSERT INTO adopcion (id_adopcion, id_animal, nombre_adoptante, telefono_adoptante, fecha, monto)
VALUES (seq_adopciones.NEXTVAL, 14, 'Hugo Vera',     '955666777', ADD_MONTHS(SYSDATE, -1), 20000);

INSERT INTO adopcion (id_adopcion, id_animal, nombre_adoptante, telefono_adoptante, fecha, monto)
VALUES (seq_adopciones.NEXTVAL, 15, 'Monica Ortiz',  '966777888', SYSDATE - 20,          30000);

INSERT INTO adopcion (id_adopcion, id_animal, nombre_adoptante, telefono_adoptante, fecha, monto)
VALUES (seq_adopciones.NEXTVAL, 16, 'Tomas Rojas',   '977888999', SYSDATE - 10,          20000);

-- =====================================================
-- 10. LISTA_ESPERA (+10)
--     (se agrega despues de las adopciones para que el trigger
--      de adopcion no las borre. Tras las pruebas de 05 quedan 11.)
-- =====================================================
INSERT INTO lista_espera (id_solicitud, id_animal, nombre_solicitante, telefono_solicitante, fecha_solicitud)
VALUES (seq_solicitudes.NEXTVAL, 1, 'Elena Cruz',    '988999000', SYSDATE - 9);

INSERT INTO lista_espera (id_solicitud, id_animal, nombre_solicitante, telefono_solicitante, fecha_solicitud)
VALUES (seq_solicitudes.NEXTVAL, 2, 'Raul Soto',     '999000111', SYSDATE - 8);

INSERT INTO lista_espera (id_solicitud, id_animal, nombre_solicitante, telefono_solicitante, fecha_solicitud)
VALUES (seq_solicitudes.NEXTVAL, 3, 'Isabel Mena',   '910111222', SYSDATE - 7);

INSERT INTO lista_espera (id_solicitud, id_animal, nombre_solicitante, telefono_solicitante, fecha_solicitud)
VALUES (seq_solicitudes.NEXTVAL, 4, 'Oscar Paredes', '911222334', SYSDATE - 6);

INSERT INTO lista_espera (id_solicitud, id_animal, nombre_solicitante, telefono_solicitante, fecha_solicitud)
VALUES (seq_solicitudes.NEXTVAL, 5, 'Natalia Reyes', '913334445', SYSDATE - 5);

INSERT INTO lista_espera (id_solicitud, id_animal, nombre_solicitante, telefono_solicitante, fecha_solicitud)
VALUES (seq_solicitudes.NEXTVAL, 6, 'Felipe Araya',  '914445556', SYSDATE - 4);

INSERT INTO lista_espera (id_solicitud, id_animal, nombre_solicitante, telefono_solicitante, fecha_solicitud)
VALUES (seq_solicitudes.NEXTVAL, 7, 'Paula Nunez',   '915556667', SYSDATE - 3);

INSERT INTO lista_espera (id_solicitud, id_animal, nombre_solicitante, telefono_solicitante, fecha_solicitud)
VALUES (seq_solicitudes.NEXTVAL, 8, 'Cristian Vega', '916667778', SYSDATE - 2);

INSERT INTO lista_espera (id_solicitud, id_animal, nombre_solicitante, telefono_solicitante, fecha_solicitud)
VALUES (seq_solicitudes.NEXTVAL, 9, 'Daniela Soto',  '917778889', SYSDATE - 1);

INSERT INTO lista_espera (id_solicitud, id_animal, nombre_solicitante, telefono_solicitante, fecha_solicitud)
VALUES (seq_solicitudes.NEXTVAL, 10, 'Gabriel Pino', '918889990', SYSDATE);

-- =====================================================
-- 11. BITACORA (+4 => 12)
--     (las adopciones anteriores ya agregaron filas por el trigger)
-- =====================================================
INSERT INTO bitacora (id_bitacora, tabla, accion, detalle, fecha)
VALUES (seq_bitacora.NEXTVAL, 'ANIMAL',    'INSERT', 'Carga de datos extra EFT', SYSDATE - 2);

INSERT INTO bitacora (id_bitacora, tabla, accion, detalle, fecha)
VALUES (seq_bitacora.NEXTVAL, 'EMPLEADO',  'INSERT', 'Carga de datos extra EFT', SYSDATE - 2);

INSERT INTO bitacora (id_bitacora, tabla, accion, detalle, fecha)
VALUES (seq_bitacora.NEXTVAL, 'COMPRAS',   'INSERT', 'Carga de datos extra EFT', SYSDATE - 1);

INSERT INTO bitacora (id_bitacora, tabla, accion, detalle, fecha)
VALUES (seq_bitacora.NEXTVAL, 'ALIMENTOS', 'INSERT', 'Carga de datos extra EFT', SYSDATE - 1);

COMMIT;

-- =====================================================
-- 12. VERIFICACION: contar filas por tabla
-- =====================================================
DECLARE
  PROCEDURE mostrar (p_tabla IN VARCHAR2) IS
    v_count NUMBER;
  BEGIN
    EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM ' || p_tabla INTO v_count;
    DBMS_OUTPUT.PUT_LINE(RPAD(p_tabla, 18) || ': ' || v_count);
  END;
BEGIN
  DBMS_OUTPUT.PUT_LINE('==========================================');
  DBMS_OUTPUT.PUT_LINE('REGISTROS POR TABLA (todas deben ser >= 10)');
  DBMS_OUTPUT.PUT_LINE('==========================================');
  mostrar('animales');
  mostrar('veterinario');
  mostrar('tipo_cuidado');
  mostrar('atencion');
  mostrar('adopcion');
  mostrar('lista_espera');
  mostrar('bitacora');
  mostrar('alimentos');
  mostrar('compras');
  mostrar('detalle_compra');
  mostrar('empleado');
  DBMS_OUTPUT.PUT_LINE('==========================================');
END;
/
