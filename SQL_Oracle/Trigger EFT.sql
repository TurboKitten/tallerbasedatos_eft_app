--TRIGGER ADOPCION
CREATE OR REPLACE TRIGGER trg_actualizar_estado_adopcion
AFTER INSERT ON adopcion
FOR EACH ROW

BEGIN
    UPDATE gato
    SET estado = 'ADOPTADO'
    WHERE id_gato = :NEW.id_gato;
END;
/

INSERT INTO adopcion (
    id_adopcion,
    id_gato,
    nombre_adoptante,
    telefono_adoptante,
    fecha_adopcion
)
VALUES (
    2,
    6,
    'Maria Gonzalez',
    '955555555',
    SYSDATE
);

COMMIT;