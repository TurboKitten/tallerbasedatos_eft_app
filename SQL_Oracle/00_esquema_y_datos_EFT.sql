-- =====================================================
-- EFT - Taller de Base de Datos 003D
-- Diego Garrido / Matias Duncker
-- 00: Eliminacion, creacion de tablas, secuencias y datos
--
-- Este script deja la base lista para todo el codigo EFT:
--   - Modelo "Refugio de Animales" (perros y gatos)
--   - Estados: DISPONIBLE / EN_TRATAMIENTO / EN_RECUPERACION / ADOPTADO
--   - Alimentos simples: id, nombre y precio
--   - Tablas de apoyo: lista_espera y bitacora (para los triggers)
--
-- Nota: la tabla ADOPCION de la EFT tenia una estructura distinta
--       (id_gato, telefono), por lo que se elimina y se recrea aqui
--       con la estructura de la EFT.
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
    'empleado', 'lista_espera', 'bitacora', 'detalle_compra',
    'compras', 'alimentos', 'proveedor', 'adopcion', 'atencion',
    'reporte_mensual', 'tipo_cuidado', 'veterinario', 'mascota', 'animales'
  );

  v_seqs t_seqs := t_seqs(
    'seq_solicitudes', 'seq_bitacora', 'seq_compras', 'seq_alimentos',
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

CREATE TABLE atencion (
    id_atencion    NUMBER(10) NOT NULL,
    id_animal      NUMBER(10) NOT NULL,
    id_cuidado     NUMBER(10) NOT NULL,
    id_veterinario NUMBER(10),
    fecha          DATE DEFAULT SYSDATE NOT NULL,
    precio_cobrado NUMBER(10) NOT NULL,
    observaciones  VARCHAR2(250),

    CONSTRAINT pk_atencion PRIMARY KEY (id_atencion),
    CONSTRAINT fk_atencion_animal FOREIGN KEY (id_animal)
        REFERENCES animales (id_animal),
    CONSTRAINT fk_atencion_cuidado FOREIGN KEY (id_cuidado)
        REFERENCES tipo_cuidado (id_cuidado),
    CONSTRAINT fk_atencion_veterinario FOREIGN KEY (id_veterinario)
        REFERENCES veterinario (id_veterinario)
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
CREATE SEQUENCE seq_compras      START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;

-- =====================================================
-- 4. DATOS DE PRUEBA
-- =====================================================

-- 4.1 Animales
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

-- 4.2 Veterinarios
INSERT INTO veterinario (id_veterinario, nombre, especialidad, telefono, estado)
VALUES (seq_veterinario.NEXTVAL, 'Diego Morales', 'Medicina general', '912345678', 'ACTIVO');

INSERT INTO veterinario (id_veterinario, nombre, especialidad, telefono, estado)
VALUES (seq_veterinario.NEXTVAL, 'Camila Soto', 'Felinos', '923456789', 'ACTIVO');

INSERT INTO veterinario (id_veterinario, nombre, especialidad, telefono, estado)
VALUES (seq_veterinario.NEXTVAL, 'Valentina Rojas', 'Cirugia', '934567890', 'INACTIVO');

-- 4.3 Tipos de cuidado
-- Cada cuidado tiene su precio de catalogo: es el valor que se copia
-- a atencion.precio_cobrado cuando se registra una atencion.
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

-- 4.4 Atenciones
-- El precio se toma del catalogo tipo_cuidado (subconsulta), igual que
-- hace pkg_salud.sp_registrar_atencion.
--
-- Firulais (1): 10.000 + 15.000 + 55.000 = 80.000
--   base 30.000 + 30% = 54.000 -> senior 30% = 37.800 -> 14 meses 20% = 30.240
INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 1, 3, NULL, SYSDATE - 100,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 3),
        'Alimentacion diaria');

INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 1, 1, 1, SYSDATE - 40,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 1),
        'Control veterinario general');

INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 1, 5, 1, SYSDATE - 20,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 5),
        'Tratamiento antiparasitario');

-- Catrina (2): control 15.000 -> tarifa 20.000 + 4.500 = 24.500 (sin descuentos)
INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 2, 1, 2, SYSDATE - 30,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 1),
        'Control de ingreso');

-- Simba (3): tratamiento reciente (se mantiene EN_TRATAMIENTO)
INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 3, 5, 1, SYSDATE - 5,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 5),
        'Aplicacion de medicamentos');

-- Rocco (5): control veterinario reciente (pasa a DISPONIBLE)
INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 5, 1, 1, SYSDATE - 10,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 1),
        'Control post operatorio');

-- Rocky (8): control 15.000 -> tarifa 30.000 + 4.500 = 34.500 (sin descuentos)
INSERT INTO atencion (id_atencion, id_animal, id_cuidado, id_veterinario, fecha, precio_cobrado, observaciones)
VALUES (seq_atencion.NEXTVAL, 8, 1, 2, SYSDATE - 25,
        (SELECT precio_cuidado FROM tipo_cuidado WHERE id_cuidado = 1),
        'Control veterinario general');

-- Bella (6), Max (7) y Lola (9): sin atenciones (se usan como casos de error/alerta)

-- 4.5 Adopciones historicas
INSERT INTO adopcion (id_adopcion, id_animal, nombre_adoptante, telefono_adoptante, fecha, monto)
VALUES (seq_adopciones.NEXTVAL, 4, 'Maria Gonzalez', '987654321', SYSDATE - 30, 25000);

INSERT INTO adopcion (id_adopcion, id_animal, nombre_adoptante, telefono_adoptante, fecha, monto)
VALUES (seq_adopciones.NEXTVAL, 10, 'Pedro Soto', '911222333', SYSDATE - 10, 32000);

-- 4.6 Lista de espera (la vacia el trigger de adopcion)
INSERT INTO lista_espera (id_solicitud, id_animal, nombre_solicitante, telefono_solicitante, fecha_solicitud)
VALUES (seq_solicitudes.NEXTVAL, 1, 'Juan Perez', '912345678', SYSDATE - 20);

INSERT INTO lista_espera (id_solicitud, id_animal, nombre_solicitante, telefono_solicitante, fecha_solicitud)
VALUES (seq_solicitudes.NEXTVAL, 1, 'Ana Ruiz', '923456789', SYSDATE - 15);

INSERT INTO lista_espera (id_solicitud, id_animal, nombre_solicitante, telefono_solicitante, fecha_solicitud)
VALUES (seq_solicitudes.NEXTVAL, 8, 'Carlos Diaz', '934567890', SYSDATE - 12);

INSERT INTO lista_espera (id_solicitud, id_animal, nombre_solicitante, telefono_solicitante, fecha_solicitud)
VALUES (seq_solicitudes.NEXTVAL, 7, 'Sofia Vera', '945678901', SYSDATE - 8);

-- 4.7 Alimentos (id, nombre y precio)
INSERT INTO alimentos (id_alimento, nombre, precio)
VALUES (seq_alimentos.NEXTVAL, 'Dog Chow', 15000);

INSERT INTO alimentos (id_alimento, nombre, precio)
VALUES (seq_alimentos.NEXTVAL, 'Whiskas', 12000);

INSERT INTO alimentos (id_alimento, nombre, precio)
VALUES (seq_alimentos.NEXTVAL, 'Cat Chow', 13000);

INSERT INTO alimentos (id_alimento, nombre, precio)
VALUES (seq_alimentos.NEXTVAL, 'Pro Plan', 18000);

--4.8 Empleados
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


COMMIT;


-- =====================================================
-- 5. VERIFICACION RAPIDA
-- =====================================================

SELECT id_animal, nombre, animal, sexo, edad, estado,
       ROUND(MONTHS_BETWEEN(SYSDATE, fecha_ingreso)) AS meses_refugio
FROM animales
ORDER BY id_animal;

SELECT COUNT(*) AS atenciones FROM atencion;
SELECT COUNT(*) AS solicitudes FROM lista_espera;
SELECT COUNT(*) AS adopciones FROM adopcion;
