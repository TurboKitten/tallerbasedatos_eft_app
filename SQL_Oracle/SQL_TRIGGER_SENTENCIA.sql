-- =====================================================
-- EFT - TRIGGER A NIVEL DE SENTENCIA (Oracle)
-- Indicador IE2.3.1: triggers a nivel de fila Y de sentencia.
--
-- Los triggers de la EP1/EP2 son FOR EACH ROW (se disparan
-- una vez por cada fila afectada). Este NO lleva esa clausula:
-- se dispara UNA SOLA VEZ por sentencia INSERT, UPDATE o DELETE
-- sobre USUARIO, sin importar cuantas filas se modifiquen.
--
-- Importante: en un trigger de sentencia NO se puede usar
-- :NEW ni :OLD. Por eso la bitacora guarda la operacion,
-- la fecha y el usuario de la base, no el id de la fila.
-- =====================================================

BEGIN
  EXECUTE IMMEDIATE 'DROP TRIGGER trg_usuario_bitacora';
EXCEPTION
  WHEN OTHERS THEN NULL;
END;
/

BEGIN
  EXECUTE IMMEDIATE 'DROP SEQUENCE seq_bitacora';
EXCEPTION
  WHEN OTHERS THEN NULL;
END;
/

BEGIN
  EXECUTE IMMEDIATE 'DROP TABLE bitacora_usuario CASCADE CONSTRAINTS';
EXCEPTION
  WHEN OTHERS THEN NULL;
END;
/

CREATE TABLE bitacora_usuario (
    id_bitacora  NUMBER(10) NOT NULL,
    tabla        VARCHAR2(30) NOT NULL,
    operacion    VARCHAR2(10) NOT NULL,
    fecha        DATE DEFAULT SYSDATE NOT NULL,
    usuario_db   VARCHAR2(30) NOT NULL,
    CONSTRAINT pk_bitacora_usuario PRIMARY KEY (id_bitacora),
    CONSTRAINT ck_bitacora_operacion CHECK (operacion IN ('INSERT', 'UPDATE', 'DELETE'))
);

CREATE SEQUENCE seq_bitacora START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;

CREATE OR REPLACE TRIGGER trg_usuario_bitacora
AFTER INSERT OR UPDATE OR DELETE ON usuario
DECLARE
    v_operacion VARCHAR2(10);
BEGIN
    IF INSERTING THEN
        v_operacion := 'INSERT';
    ELSIF UPDATING THEN
        v_operacion := 'UPDATE';
    ELSE
        v_operacion := 'DELETE';
    END IF;

    INSERT INTO bitacora_usuario (id_bitacora, tabla, operacion, fecha, usuario_db)
    VALUES (seq_bitacora.NEXTVAL, 'USUARIO', v_operacion, SYSDATE, USER);
END;
/

-- =====================================================
-- PRUEBA
-- =====================================================
INSERT INTO usuario (id_usuario, email, password_hash, tipo_usuario, rut_empleado)
VALUES (99, 'trigger.prueba@correo.cl', 'HASH_PRUEBA', 'CLIENTE', NULL);

UPDATE usuario SET estado = 'INACTIVO' WHERE id_usuario = 99;

DELETE FROM usuario WHERE id_usuario = 99;

COMMIT;

-- Resultado esperado: 3 filas (una por sentencia, no por fila).
SELECT id_bitacora, tabla, operacion, fecha, usuario_db
FROM bitacora_usuario
ORDER BY id_bitacora;

-- Comparacion para la exposicion:
--   FOR EACH ROW  -> trg_actualizar_estado_adopcion (EP1)
--   Sin FOR EACH ROW -> trg_usuario_bitacora (este archivo)
-- =====================================================
