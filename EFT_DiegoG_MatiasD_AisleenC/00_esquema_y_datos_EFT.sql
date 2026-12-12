-- =====================================================
-- EFT - Taller de Base de Datos 003D
-- Diego Garrido / Matias Duncker / Aisleen Ceron
-- 00: Eliminacion, creacion de TODAS las tablas, secuencias
--     y TODOS los datos de prueba (un solo archivo).
--
-- Reemplaza a 00_esquema_y_datos_EFT.sql + 06_datos_extra_EFT.sql
-- + SQL_USUARIO.sql. Despues de este archivo se ejecutan
-- 01_funciones, 02_procedimientos, 03_packages y 04_triggers.
--
-- Cambio principal: ATENCION tiene rut_empleado (FK a EMPLEADO).
-- =====================================================

SET SERVEROUTPUT ON;

-- =====================================================
-- 1. ELIMINACION DE OBJETOS (para poder re-ejecutar limpio)
-- =====================================================

DECLARE
  TYPE t_tablas IS TABLE OF VARCHAR2(128);
  TYPE t_seqs   IS TABLE OF VARCHAR2(128);

  -- 'mascota', 'proveedor', 'reporte_mensual' y 'seq_mascota'/'seq_proveedor'
  -- se quedan en la lista por si existe una version anterior del esquema.
  v_tablas t_tablas := t_tablas(
    'usuario', 'empleado', 'lista_espera', 'bitacora', 'detalle_compra',
    'compras', 'alimentos', 'proveedor', 'adopcion', 'atencion',
    'reporte_mensual', 'tipo_cuidado', 'veterinario', 'mascota', 'animales'
  );

  v_seqs t_seqs := t_seqs(
    'seq_usuario', 'seq_solicitudes', 'seq_bitacora', 'seq_compras', 'seq_alimentos',
    'seq_proveedor', 'seq_adopciones', 'seq_atencion', 'seq_tipo_cuidado',
    'seq_veterinario', 'seq_mascota', 'seq_animal'
  );
BEGIN
  FOR i IN 1 .. v_tablas.COUNT LOOP
    BEGIN
      EXECUTE IMMEDIATE 'DROP TABLE ' || v_tablas(i) || ' CASCADE CONSTRAINTS';
    EXCEPTION
      WHEN OTHERS THEN NULL;   -- si no existe, seguimos
    END;
  END LOOP;

  FOR i IN 1 .. v_seqs.COUNT LOOP
    BEGIN
      EXECUTE IMMEDIATE 'DROP SEQUENCE ' || v_seqs(i);
    EXCEPTION
      WHEN OTHERS THEN NULL;
    END;
  END LOOP;

  DBMS_OUTPUT.PUT_LINE('Esquema limpiado.');
END;
/

-- =====================================================
-- 2. TABLAS
-- =====================================================

-- Un animal del refugio: solo los datos que realmente se llevan.
-- La edad se guarda en anios (no se calcula de una fecha de nacimiento).
CREATE TABLE animales (
    id_animal     NUMBER(10) NOT NULL,
    nombre        VARCHAR2(50) NOT NULL,
    animal        VARCHAR2(20) NOT NULL,
    sexo          CHAR(1),
    edad          NUMBER(3),
    fecha_ingreso DATE DEFAULT SYSDATE NOT NULL,
    estado        VARCHAR2(20) DEFAULT 'DISPONIBLE' NOT NULL,

    CONSTRAINT pk_animales PRIMARY KEY (id_animal),
    CONSTRAINT ck_animales_animal CHECK (animal IN ('PERRO', 'GATO')),
    CONSTRAINT ck_animales_sexo   CHECK (sexo IN ('M', 'F')),
    CONSTRAINT ck_animales_estado CHECK (
        estado IN ('DISPONIBLE', 'EN_TRATAMIENTO', 'EN_RECUPERACION', 'ADOPTADO')
    ),
    CONSTRAINT ck_animales_edad CHECK (edad >= 0)
);

CREATE TABLE veterinario (
    id_veterinario NUMBER(10) NOT NULL,
    nombre         VARCHAR2(100) NOT NULL,
    especialidad   VARCHAR2(50),
    telefono       VARCHAR2(20),
    estado         VARCHAR2(20) DEFAULT 'ACTIVO' NOT NULL,

    CONSTRAINT pk_veterinario PRIMARY KEY (id_veterinario),
    CONSTRAINT ck_veterinario_estado CHECK (estado IN ('ACTIVO', 'INACTIVO'))
);

CREATE TABLE tipo_cuidado (
    id_cuidado     NUMBER(10) NOT NULL,
    nombre         VARCHAR2(50) NOT NULL,
    categoria      VARCHAR2(30) NOT NULL,
    precio_cuidado NUMBER(10) NOT NULL,

    CONSTRAINT pk_tipo_cuidado PRIMARY KEY (id_cuidado),
    CONSTRAINT ck_tipo_cuidado_categoria CHECK (
        categoria IN ('VETERINARIA', 'HIGIENE', 'ALIMENTACION', 'PASEO')
    ),
    CONSTRAINT ck_tipo_cuidado_precio CHECK (precio_cuidado > 0)
);

CREATE TABLE EMPLEADO (
    rut_empleado NUMBER(8) NOT NULL,
    nombre       VARCHAR2(50) NOT NULL,
    apellido     VARCHAR2(50) NOT NULL,
    telefono     VARCHAR2(20),

    CONSTRAINT PK_EMPLEADO
        PRIMARY KEY (RUT_EMPLEADO),

    CONSTRAINT CK_EMPLEADO_RUT
        CHECK (RUT_EMPLEADO BETWEEN 1000000 AND 99999999)
);

-- Usuarios de la aplicacion web (inicio de sesion).
-- El perfil (nombre, direccion, tema) esta en MongoDB:
-- el id_usuario de Oracle es el _id del documento en MongoDB.
CREATE TABLE usuario (
    id_usuario      NUMBER(10) NOT NULL,
    email           VARCHAR2(120) NOT NULL,
    password_hash   VARCHAR2(128) NOT NULL,
    tipo_usuario    VARCHAR2(10) NOT NULL,
    rut_empleado    NUMBER(8),
    estado          VARCHAR2(10) DEFAULT 'ACTIVO' NOT NULL,
    fecha_creacion  DATE DEFAULT SYSDATE NOT NULL,

    CONSTRAINT pk_usuario PRIMARY KEY (id_usuario),
    CONSTRAINT uq_usuario_email UNIQUE (email),
    CONSTRAINT uq_usuario_rut UNIQUE (rut_empleado),
    CONSTRAINT ck_usuario_tipo CHECK (tipo_usuario IN ('EMPLEADO', 'CLIENTE')),
    CONSTRAINT ck_usuario_estado CHECK (estado IN ('ACTIVO', 'INACTIVO')),

    -- Aqui se concreta "relacionarla con empleado en ALGUNOS casos":
    -- si es EMPLEADO debe tener rut; si es CLIENTE no debe tenerlo.
    CONSTRAINT ck_usuario_rut_segun_tipo CHECK (
        (tipo_usuario = 'EMPLEADO' AND rut_empleado IS NOT NULL)
        OR
        (tipo_usuario = 'CLIENTE'  AND rut_empleado IS NULL)
    ),

    CONSTRAINT fk_usuario_empleado FOREIGN KEY (rut_empleado)
        REFERENCES empleado (rut_empleado)
);

-- Una atencion la realiza un veterinario, un empleado o ambos.
-- rut_empleado puede ser NULL (por ejemplo, un control veterinario
-- sin ayuda de un empleado), pero nunca pueden faltar los dos.
CREATE TABLE atencion (
    id_atencion    NUMBER(10) NOT NULL,
    id_animal      NUMBER(10) NOT NULL,
    id_cuidado     NUMBER(10) NOT NULL,
    id_veterinario NUMBER(10),
    rut_empleado   NUMBER(8),
    fecha          DATE DEFAULT SYSDATE NOT NULL,
    precio_cobrado NUMBER(10) NOT NULL,
    observaciones  VARCHAR2(250),

    CONSTRAINT pk_atencion PRIMARY KEY (id_atencion),
    CONSTRAINT fk_atencion_animal FOREIGN KEY (id_animal)
        REFERENCES animales (id_animal),
    CONSTRAINT fk_atencion_cuidado FOREIGN KEY (id_cuidado)
        REFERENCES tipo_cuidado (id_cuidado),
    CONSTRAINT fk_atencion_veterinario FOREIGN KEY (id_veterinario)
        REFERENCES veterinario (id_veterinario),
    CONSTRAINT fk_atencion_empleado FOREIGN KEY (rut_empleado)
        REFERENCES empleado (rut_empleado),
    CONSTRAINT ck_atencion_responsable CHECK (
        id_veterinario IS NOT NULL OR rut_empleado IS NOT NULL
    )
);

CREATE TABLE adopcion (
    id_adopcion       NUMBER(10) NOT NULL,
    id_animal         NUMBER(10) NOT NULL,
    nombre_adoptante  VARCHAR2(100) NOT NULL,
    telefono_adoptante VARCHAR2(20) NOT NULL,
    fecha             DATE DEFAULT SYSDATE NOT NULL,
    monto             NUMBER(10) DEFAULT 0 NOT NULL,

    CONSTRAINT pk_adopcion PRIMARY KEY (id_adopcion),
    CONSTRAINT fk_adopcion_animal FOREIGN KEY (id_animal)
        REFERENCES animales (id_animal),
    CONSTRAINT uq_adopcion_animal UNIQUE (id_animal)
);

CREATE TABLE lista_espera (
    id_solicitud        NUMBER(10) NOT NULL,
    id_animal           NUMBER(10) NOT NULL,
    nombre_solicitante  VARCHAR2(100) NOT NULL,
    telefono_solicitante VARCHAR2(20) NOT NULL,
    fecha_solicitud     DATE DEFAULT SYSDATE NOT NULL,

    CONSTRAINT pk_lista_espera PRIMARY KEY (id_solicitud),
    CONSTRAINT fk_lista_espera_animal FOREIGN KEY (id_animal)
        REFERENCES animales (id_animal)
);

CREATE TABLE bitacora (
    id_bitacora NUMBER(10) NOT NULL,
    tabla       VARCHAR2(30) NOT NULL,
    accion      VARCHAR2(10) NOT NULL,
    detalle     VARCHAR2(400) NOT NULL,
    fecha       DATE DEFAULT SYSDATE NOT NULL,

    CONSTRAINT pk_bitacora PRIMARY KEY (id_bitacora)
);

CREATE TABLE alimentos (
    id_alimento NUMBER(10) NOT NULL,
    nombre      VARCHAR2(100) NOT NULL,
    precio      NUMBER(10) NOT NULL,

    CONSTRAINT pk_alimentos PRIMARY KEY (id_alimento),
    CONSTRAINT ck_alimentos_precio CHECK (precio > 0)
);

CREATE TABLE compras (
    id_compra NUMBER(10) NOT NULL,
    fecha     DATE DEFAULT SYSDATE NOT NULL,
    refugio   VARCHAR2(100) NOT NULL,
    total     NUMBER(12) DEFAULT 0 NOT NULL,

    CONSTRAINT pk_compras PRIMARY KEY (id_compra)
);

CREATE TABLE detalle_compra (
    id_compra       NUMBER(10) NOT NULL,
    id_alimento     NUMBER(10) NOT NULL,
    cantidad        NUMBER(8) NOT NULL,
    precio_unitario NUMBER(10) NOT NULL,

    CONSTRAINT pk_detalle_compra PRIMARY KEY (id_compra, id_alimento),
    CONSTRAINT fk_detalle_compra FOREIGN KEY (id_compra)
        REFERENCES compras (id_compra),
    CONSTRAINT fk_detalle_alimento FOREIGN KEY (id_alimento)
        REFERENCES alimentos (id_alimento),
    CONSTRAINT ck_detalle_cantidad CHECK (cantidad > 0)
);

-- =====================================================
-- 3. SECUENCIAS
-- =====================================================

CREATE SEQUENCE seq_animal       START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_veterinario  START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_tipo_cuidado START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_atencion     START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_adopciones   START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_solicitudes  START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_bitacora     START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_alimentos    START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;
-- seq_compras parte en 110 porque las compras 101 a 109 se insertan con id fijo
CREATE SEQUENCE seq_compras      START WITH 110 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_usuario      START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;

-- =====================================================
-- 4. DATOS DE PRUEBA
-- =====================================================

-- -----------------------------------------------------
-- 4.1 Animales (16)
-- -----------------------------------------------------
-- Firulais (1): PERRO senior (9 anios) con 14 meses en el refugio
INSERT INTO animales (id_animal, nombre, animal, sexo, edad, fecha_ingreso, estado)
VALUES (seq_animal.NEXTVAL, 'Firulais', 'PERRO', 'M', 9, ADD_MONTHS(SYSDATE, -14), 'DISPONIBLE');

-- Catrina (2): GATO joven, recien ingresada
INSERT INTO animales (id_animal, nombre, animal, sexo, edad, fecha_ingreso, estado)
VALUES (seq_animal.NEXTVAL, 'Catrina', 'GATO', 'F', 2, SYSDATE - 30, 'DISPONIBLE');

-- Simba (3): GATO en tratamiento con atencion reciente
INSERT INTO animales (id_animal, nombre, animal, sexo, edad, fecha_ingreso, estado)
VALUES (seq_animal.NEXTVAL, 'Simba', 'GATO', 'M', 5, SYSDATE - 90, 'EN_TRATAMIENTO');

-- Nala (4): GATO ya adoptada (para probar errores)
INSERT INTO animales (id_animal, nombre, animal, sexo, edad, fecha_ingreso, estado)
VALUES (seq_animal.NEXTVAL, 'Nala', 'GATO', 'F', 4, SYSDATE - 200, 'ADOPTADO');

-- Rocco (5): PERRO en recuperacion con control veterinario reciente
INSERT INTO animales (id_animal, nombre, animal, sexo, edad, fecha_ingreso, estado)
VALUES (seq_animal.NEXTVAL, 'Rocco', 'PERRO', 'M', 3, SYSDATE - 70, 'EN_RECUPERACION');

-- Bella (6): GATO en tratamiento SIN atenciones recientes
INSERT INTO animales (id_animal, nombre, animal, sexo, edad, fecha_ingreso, estado)
VALUES (seq_animal.NEXTVAL, 'Bella', 'GATO', 'F', 1, SYSDATE - 45, 'EN_TRATAMIENTO');

-- Max (7): PERRO disponible SIN control veterinario (para probar error de adopcion)
INSERT INTO animales (id_animal, nombre, animal, sexo, edad, fecha_ingreso, estado)
VALUES (seq_animal.NEXTVAL, 'Max', 'PERRO', 'M', 1, SYSDATE - 10, 'DISPONIBLE');

-- Rocky (8): PERRO disponible CON control reciente (se adopta en el lote)
INSERT INTO animales (id_animal, nombre, animal, sexo, edad, fecha_ingreso, estado)
VALUES (seq_animal.NEXTVAL, 'Rocky', 'PERRO', 'M', 3, SYSDATE - 60, 'DISPONIBLE');

-- Lola (9): GATO recien ingresada sin atenciones
INSERT INTO animales (id_animal, nombre, animal, sexo, edad, fecha_ingreso, estado)
VALUES (seq_animal.NEXTVAL, 'Lola', 'GATO', 'F', 0, SYSDATE - 5, 'DISPONIBLE');

-- Toby (10): PERRO adoptado hace 10 dias
INSERT INTO animales (id_animal, nombre, animal, sexo, edad, fecha_ingreso, estado)
VALUES (seq_animal.NEXTVAL, 'Toby', 'PERRO', 'M', 2, SYSDATE - 150, 'ADOPTADO');

-- Animales 11 a 16: ya adoptados (ver 4.7)
INSERT INTO animales (id_animal, nombre, animal, sexo, edad, fecha_ingreso, estado)
VALUES (seq_animal.NEXTVAL, 'Luna',   'GATO',  'F', 1, SYSDATE - 100, 'ADOPTADO');

INSERT INTO animales (id_animal, nombre, animal, sexo, edad, fecha_ingreso, estado)
VALUES (seq_animal.NEXTVAL, 'Thor',   'PERRO', 'M', 2, SYSDATE - 130, 'ADOPTADO');

INSERT INTO animales (id_animal, nombre, animal, sexo, edad, fecha_ingreso, estado)
VALUES (seq_animal.NEXTVAL, 'Milo',   'GATO',  'M', 0, SYSDATE - 160, 'ADOPTADO');

INSERT INTO animales (id_animal, nombre, animal, sexo, edad, fecha_ingreso, estado)
VALUES (seq_animal.NEXTVAL, 'Kira',   'PERRO', 'F', 4, SYSDATE - 80, 'ADOPTADO');

INSERT INTO animales (id_animal, nombre, animal, sexo, edad, fecha_ingreso, estado)
VALUES (seq_animal.NEXTVAL, 'Simona', 'GATO',  'F', 1, SYSDATE - 35, 'ADOPTADO');

INSERT INTO animales (id_animal, nombre, animal, sexo, edad, fecha_ingreso, estado)
VALUES (seq_animal.NEXTVAL, 'Rex',    'PERRO', 'M', 3, SYSDATE - 65, 'ADOPTADO');

-- -----------------------------------------------------
-- 4.2 Veterinarios (10)
-- -----------------------------------------------------
INSERT INTO veterinario (id_veterinario, nombre, especialidad, telefono, estado)
VALUES (seq_veterinario.NEXTVAL, 'Diego Morales', 'Medicina general', '912345678', 'ACTIVO');

INSERT INTO veterinario (id_veterinario, nombre, especialidad, telefono, estado)
VALUES (seq_veterinario.NEXTVAL, 'Camila Soto', 'Felinos', '923456789', 'ACTIVO');

INSERT INTO veterinario (id_veterinario, nombre, especialidad, telefono, estado)
VALUES (seq_veterinario.NEXTVAL, 'Valentina Rojas', 'Cirugia', '934567890', 'INACTIVO');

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

-- -----------------------------------------------------
-- 4.3 Tipos de cuidado (10)
-- Cada cuidado tiene su precio de catalogo: es el valor que se copia
-- a atencion.precio_cobrado cuando se registra una atencion.
-- -----------------------------------------------------
INSERT INTO tipo_cuidado (id_cuidado, nombre, categoria, precio_cuidado)
VALUES (seq_tipo_cuidado.NEXTVAL, 'Control veterinario', 'VETERINARIA',  15000);

INSERT INTO tipo_cuidado (id_cuidado, nombre, categoria, precio_cuidado)
VALUES (seq_tipo_cuidado.NEXTVAL, 'Vacunacion', 'VETERINARIA',  20000);

INSERT INTO tipo_cuidado (id_cuidado, nombre, categoria, precio_cuidado)
VALUES (seq_tipo_cuidado.NEXTVAL, 'Alimentacion', 'ALIMENTACION', 10000);

INSERT INTO tipo_cuidado (id_cuidado, nombre, categoria, precio_cuidado)
VALUES (seq_tipo_cuidado.NEXTVAL, 'Limpieza', 'HIGIENE',  8000);

INSERT INTO tipo_cuidado (id_cuidado, nombre, categoria, precio_cuidado)
VALUES (seq_tipo_cuidado.NEXTVAL, 'Tratamiento', 'VETERINARIA',  55000);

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

-- -----------------------------------------------------
-- 4.4 Empleados (10)
-- Se insertan antes de usuario y atencion, porque ambas
-- tablas referencian a empleado.
-- -----------------------------------------------------
INSERT INTO EMPLEADO (
    rut_empleado,
    nombre,
    apellido,
    telefono
)

VALUES (
    12345678,
    'Camila',
    'Soto',
    '912345678'
);

INSERT INTO EMPLEADO (
    rut_empleado,
    nombre,
    apellido,
    telefono
)
VALUES (
    23456789,
    'Diego',
    'Morales',
    '923456789'
);

INSERT INTO EMPLEADO (
    rut_empleado,
    nombre,
    apellido,
    telefono
)
VALUES (
    34567890,
    'Valentina',
    'Rojas',
    '934567890'
);

INSERT INTO EMPLEADO (
    rut_empleado,
    nombre,
    apellido,
    telefono
)
VALUES (
    45678901,
    'Sebastian',
    'Perez',
    '945678901'
);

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

-- -----------------------------------------------------
-- 4.5 Usuarios de la aplicacion (6)
-- Los id_usuario (1..6) son los mismos _id de info_usuario en MongoDB.
-- password_hash es un valor ilustrativo.
-- -----------------------------------------------------
-- Usuarios EMPLEADO: llevan rut_empleado (FK a EMPLEADO)
INSERT INTO usuario (id_usuario, email, password_hash, tipo_usuario, rut_empleado)
VALUES (seq_usuario.NEXTVAL, 'camila.soto@refugio.cl',
        'HASH_5E884898DA28047151D0E56F8DC6292773603D0D6', 'EMPLEADO', 12345678);

INSERT INTO usuario (id_usuario, email, password_hash, tipo_usuario, rut_empleado)
VALUES (seq_usuario.NEXTVAL, 'diego.morales@refugio.cl',
        'HASH_6CB75F652A9B527EBD0E7C2C3A6E1B4F8D9A0E11', 'EMPLEADO', 23456789);

INSERT INTO usuario (id_usuario, email, password_hash, tipo_usuario, rut_empleado)
VALUES (seq_usuario.NEXTVAL, 'valentina.rojas@refugio.cl',
        'HASH_7A1B2C3D4E5F60718293001ABCDEF0123456789AB', 'EMPLEADO', 34567890);

-- Usuarios CLIENTE: rut_empleado IS NULL
INSERT INTO usuario (id_usuario, email, password_hash, tipo_usuario, rut_empleado)
VALUES (seq_usuario.NEXTVAL, 'juan.perez@correo.cl',
        'HASH_8B2C3D4E5F60718293001ABCDEF0123456789ABCD', 'CLIENTE', NULL);

INSERT INTO usuario (id_usuario, email, password_hash, tipo_usuario, rut_empleado)
VALUES (seq_usuario.NEXTVAL, 'maria.gonzalez@correo.cl',
        'HASH_9C3D4E5F60718293001ABCDEF0123456789ABCDE', 'CLIENTE', NULL);

INSERT INTO usuario (id_usuario, email, password_hash, tipo_usuario, rut_empleado)
VALUES (seq_usuario.NEXTVAL, 'sebastian.perez@refugio.cl',
        'HASH_0D4E5F60718293001ABCDEF0123456789ABCDEF0', 'EMPLEADO', 45678901);

-- -----------------------------------------------------
-- 4.6 Atenciones (22)
-- rut_empleado: empleado que realizo o apoyo la atencion.
-- - Higiene y alimentacion: siempre tienen empleado.
-- - Veterinarias: pueden quedar con rut_empleado NULL.
-- Nunca faltan los dos (restriccion ck_atencion_responsable).
-- El precio se toma del catalogo tipo_cuidado (subconsulta).
-- -----------------------------------------------------
-- Firulais (1): 10.000 + 15.000 + 55.000 = 80.000
--   base 30.000 + 30% = 54.000 -> senior 30% = 37.800 -> 14 meses 20% = 30.240
INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, rut_empleado, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 1, 3, NULL, 12345678, SYSDATE - 100,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 3),
        'Alimentacion diaria');

INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, rut_empleado, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 1, 1, 1, NULL, SYSDATE - 40,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 1),
        'Control veterinario general');

INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, rut_empleado, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 1, 5, 1, 23456789, SYSDATE - 20,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 5),
        'Tratamiento antiparasitario');

-- Catrina (2): control 15.000 -> tarifa 20.000 + 4.500 = 24.500 (sin descuentos)
INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, rut_empleado, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 2, 1, 2, NULL, SYSDATE - 30,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 1),
        'Control de ingreso');

-- Simba (3): tratamiento reciente (se mantiene EN_TRATAMIENTO)
INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, rut_empleado, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 3, 5, 1, 34567890, SYSDATE - 5,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 5),
        'Aplicacion de medicamentos');

-- Rocco (5): control veterinario reciente (pasa a DISPONIBLE)
INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, rut_empleado, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 5, 1, 1, NULL, SYSDATE - 10,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 1),
        'Control post operatorio');

-- Rocky (8): control 15.000 -> tarifa 30.000 + 4.500 = 34.500 (sin descuentos)
INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, rut_empleado, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 8, 1, 2, 45678901, SYSDATE - 25,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 1),
        'Control veterinario general');

-- Bella (6), Max (7) y Lola (9): sin atenciones (casos de error/alerta)

-- Animales 11 a 13: atenciones historicas
INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, rut_empleado, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 11, 1, 1, NULL, ADD_MONTHS(SYSDATE, -3),
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 1),
        'Control historico');

INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, rut_empleado, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 12, 6, 2, 56789012, ADD_MONTHS(SYSDATE, -4),
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 6),
        'Desparasitacion');

INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, rut_empleado, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 13, 4, NULL, 67890123, ADD_MONTHS(SYSDATE, -5),
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 4),
        'Limpieza');

-- Cuidados diarios realizados por empleados (sin veterinario)
-- Nala (4): Camila Soto
INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, rut_empleado, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 4, 3, NULL, 12345678, SYSDATE - 150,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 3),
        'Alimentacion diaria');

INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, rut_empleado, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 4, 4, NULL, 12345678, SYSDATE - 120,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 4),
        'Limpieza del canil');

-- Toby (10): Diego Morales y Valentina Munoz
INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, rut_empleado, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 10, 3, NULL, 23456789, SYSDATE - 140,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 3),
        'Alimentacion diaria');

INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, rut_empleado, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 10, 9, NULL, 78901234, SYSDATE - 130,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 9),
        'Corte de unas');

-- Kira (14): Ignacio Castro y Camila Herrera
INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, rut_empleado, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 14, 8, NULL, 89012345, SYSDATE - 70,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 8),
        'Bano medicado');

INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, rut_empleado, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 14, 4, NULL, 90123456, SYSDATE - 60,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 4),
        'Limpieza');

INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, rut_empleado, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 14, 3, NULL, 90123456, SYSDATE - 35,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 3),
        'Alimentacion diaria');

-- Simona (15): Francisco Diaz y Jorge Silva
INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, rut_empleado, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 15, 10, NULL, 67890123, SYSDATE - 28,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 10),
        'Dieta especial');

INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, rut_empleado, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 15, 3, NULL, 11111111, SYSDATE - 25,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 3),
        'Alimentacion diaria');

-- Rex (16): Claudia Rojas, Sebastian Perez y Jorge Silva
INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, rut_empleado, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 16, 3, NULL, 56789012, SYSDATE - 50,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 3),
        'Alimentacion diaria');

INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, rut_empleado, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 16, 8, NULL, 45678901, SYSDATE - 40,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 8),
        'Bano medicado');

INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, rut_empleado, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 16, 9, NULL, 11111111, SYSDATE - 15,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 9),
        'Corte de unas');

-- -----------------------------------------------------
-- 4.7 Adopciones (8)
-- Los animales adoptados ya se insertaron con estado ADOPTADO,
-- porque en este punto todavia no existe el trigger de adopcion.
-- -----------------------------------------------------
INSERT INTO adopcion (id_adopcion, id_animal, nombre_adoptante, telefono_adoptante, fecha, monto)
VALUES (seq_adopciones.NEXTVAL, 4, 'Maria Gonzalez', '987654321', SYSDATE - 30, 25000);

INSERT INTO adopcion (id_adopcion, id_animal, nombre_adoptante, telefono_adoptante, fecha, monto)
VALUES (seq_adopciones.NEXTVAL, 10, 'Pedro Soto', '911222333', SYSDATE - 10, 32000);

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

-- -----------------------------------------------------
-- 4.8 Lista de espera (12)
-- Solo animales no adoptados: al adoptar, el trigger vacia sus solicitudes.
-- -----------------------------------------------------
INSERT INTO lista_espera (id_solicitud, id_animal, nombre_solicitante, telefono_solicitante, fecha_solicitud)
VALUES (seq_solicitudes.NEXTVAL, 1, 'Juan Perez', '912345678', SYSDATE - 20);

INSERT INTO lista_espera (id_solicitud, id_animal, nombre_solicitante, telefono_solicitante, fecha_solicitud)
VALUES (seq_solicitudes.NEXTVAL, 1, 'Ana Ruiz', '923456789', SYSDATE - 15);

INSERT INTO lista_espera (id_solicitud, id_animal, nombre_solicitante, telefono_solicitante, fecha_solicitud)
VALUES (seq_solicitudes.NEXTVAL, 8, 'Carlos Diaz', '934567890', SYSDATE - 12);

INSERT INTO lista_espera (id_solicitud, id_animal, nombre_solicitante, telefono_solicitante, fecha_solicitud)
VALUES (seq_solicitudes.NEXTVAL, 7, 'Sofia Vera', '945678901', SYSDATE - 8);

INSERT INTO lista_espera (id_solicitud, id_animal, nombre_solicitante, telefono_solicitante, fecha_solicitud)
VALUES (seq_solicitudes.NEXTVAL, 1, 'Elena Cruz',    '988999000', SYSDATE - 9);

INSERT INTO lista_espera (id_solicitud, id_animal, nombre_solicitante, telefono_solicitante, fecha_solicitud)
VALUES (seq_solicitudes.NEXTVAL, 2, 'Raul Soto',     '999000111', SYSDATE - 8);

INSERT INTO lista_espera (id_solicitud, id_animal, nombre_solicitante, telefono_solicitante, fecha_solicitud)
VALUES (seq_solicitudes.NEXTVAL, 3, 'Isabel Mena',   '910111222', SYSDATE - 7);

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

-- -----------------------------------------------------
-- 4.9 Alimentos (10)
-- -----------------------------------------------------
INSERT INTO alimentos (id_alimento, nombre, precio)
VALUES (seq_alimentos.NEXTVAL, 'Dog Chow', 15000);

INSERT INTO alimentos (id_alimento, nombre, precio)
VALUES (seq_alimentos.NEXTVAL, 'Whiskas', 12000);

INSERT INTO alimentos (id_alimento, nombre, precio)
VALUES (seq_alimentos.NEXTVAL, 'Cat Chow', 13000);

INSERT INTO alimentos (id_alimento, nombre, precio)
VALUES (seq_alimentos.NEXTVAL, 'Pro Plan', 18000);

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

-- -----------------------------------------------------
-- 4.10 Compras (9)
-- El total ya viene calculado (cantidad x precio_unitario del detalle),
-- porque el trigger trg_total_compra se crea despues (04_triggers_EFT.sql).
-- Las compras 108 y 109 no tienen detalle: su total es 0.
-- -----------------------------------------------------
INSERT INTO compras (id_compra, fecha, refugio, total)
VALUES (101, ADD_MONTHS(SYSDATE, -6), 'Refugio Central', 111000);

INSERT INTO compras (id_compra, fecha, refugio, total)
VALUES (102, ADD_MONTHS(SYSDATE, -5), 'Refugio Central', 166000);

INSERT INTO compras (id_compra, fecha, refugio, total)
VALUES (103, ADD_MONTHS(SYSDATE, -4), 'Refugio Central', 800000);

INSERT INTO compras (id_compra, fecha, refugio, total)
VALUES (104, ADD_MONTHS(SYSDATE, -3), 'Refugio Central', 700000);

INSERT INTO compras (id_compra, fecha, refugio, total)
VALUES (105, ADD_MONTHS(SYSDATE, -2), 'Refugio Central', 480000);

INSERT INTO compras (id_compra, fecha, refugio, total)
VALUES (106, ADD_MONTHS(SYSDATE, -2), 'Refugio Central', 60000);

INSERT INTO compras (id_compra, fecha, refugio, total)
VALUES (107, ADD_MONTHS(SYSDATE, -1), 'Refugio Central', 37500);

INSERT INTO compras (id_compra, fecha, refugio, total)
VALUES (108, ADD_MONTHS(SYSDATE, -1), 'Refugio Central', 0);

INSERT INTO compras (id_compra, fecha, refugio, total)
VALUES (109, ADD_MONTHS(SYSDATE, -1), 'Refugio Central', 0);

-- -----------------------------------------------------
-- 4.11 Detalle de compras (10)
-- -----------------------------------------------------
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

-- -----------------------------------------------------
-- 4.12 Bitacora (4)
-- -----------------------------------------------------
INSERT INTO bitacora (id_bitacora, tabla, accion, detalle, fecha)
VALUES (seq_bitacora.NEXTVAL, 'ANIMAL',    'INSERT', 'Carga inicial de datos', SYSDATE - 2);

INSERT INTO bitacora (id_bitacora, tabla, accion, detalle, fecha)
VALUES (seq_bitacora.NEXTVAL, 'EMPLEADO',  'INSERT', 'Carga inicial de datos', SYSDATE - 2);

INSERT INTO bitacora (id_bitacora, tabla, accion, detalle, fecha)
VALUES (seq_bitacora.NEXTVAL, 'COMPRAS',   'INSERT', 'Carga inicial de datos', SYSDATE - 1);

INSERT INTO bitacora (id_bitacora, tabla, accion, detalle, fecha)
VALUES (seq_bitacora.NEXTVAL, 'ALIMENTOS', 'INSERT', 'Carga inicial de datos', SYSDATE - 1);

COMMIT;

-- =====================================================
-- 5. VERIFICACION: registros por tabla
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
  DBMS_OUTPUT.PUT_LINE('REGISTROS POR TABLA');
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
  mostrar('usuario');
  DBMS_OUTPUT.PUT_LINE('==========================================');
END;
/
