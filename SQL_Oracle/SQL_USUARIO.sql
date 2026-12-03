-- =====================================================
-- EP3 - NUEVA TABLA USUARIO (Oracle)
--
-- Convivencia con MongoDB:
--   Oracle guarda SOLO lo necesario para la logica de
--   inicio de sesion: email, password_hash, tipo y estado.
--   MongoDB guarda el perfil: nombre, direccion, telefono,
--   edad y el tema visual. El id_usuario de Oracle ES el
--   _id del documento en MongoDB (un solo identificador).
--
-- Relacion con EMPLEADO: solo algunos usuarios son
-- empleados (tipo_usuario = 'EMPLEADO' y rut_empleado NOT NULL).
-- Los clientes no tienen rut_empleado (de cara al futuro).
-- =====================================================

BEGIN
  EXECUTE IMMEDIATE 'DROP TABLE usuario CASCADE CONSTRAINTS';
EXCEPTION
  WHEN OTHERS THEN NULL;   -- si no existe, seguimos
END;
/

BEGIN
  EXECUTE IMMEDIATE 'DROP SEQUENCE seq_usuario';
EXCEPTION
  WHEN OTHERS THEN NULL;
END;
/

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

CREATE SEQUENCE seq_usuario START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;

-- =====================================================
-- DATOS DE PRUEBA
-- Los id_usuario generados (1..6) son los mismos que se
-- usan en MONGO_01_modelo_y_carga.js
-- Nota: password_hash es un valor ilustrativo. En un
-- sistema real se generaria con DBMS_CRYPTO.HASH.
-- =====================================================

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

COMMIT;

-- =====================================================
-- CONSULTAS DE LA DEMOSTRACION
-- 1) SQL devuelve el ID; ese ID se usa luego en mongosh.
-- =====================================================
SELECT id_usuario, email, tipo_usuario, estado
FROM usuario
WHERE email = 'juan.perez@correo.cl';

-- 2) Los usuarios EMPLEADO se pueden cruzar con EMPLEADO (EP1/EP2).
SELECT u.id_usuario, u.email, e.nombre, e.apellido
FROM usuario u
JOIN empleado e ON u.rut_empleado = e.rut_empleado
ORDER BY u.id_usuario;
