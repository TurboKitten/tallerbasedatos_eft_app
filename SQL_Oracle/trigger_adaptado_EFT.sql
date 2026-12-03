-- =====================================================
-- EFT - Adaptacion de "Trigger EFT ...sql"
-- Original: trg_actualizar_estado_adopcion (sobre gato / id_gato)
-- Adaptado: trg_actualizar_estado_adopcion_eft (sobre animales / id_animal)
--
-- Requiere: tabla adopcion (id_adopcion, id_animal, nombre_adoptante,
--           telefono_adoptante, fecha, monto) y seq_adopciones.
-- =====================================================

SET SERVEROUTPUT ON;

CREATE OR REPLACE TRIGGER trg_actualizar_estado_adopcion_eft
AFTER INSERT ON adopcion
FOR EACH ROW
BEGIN
  UPDATE animales
  SET estado = 'ADOPTADO'
  WHERE id_animal = :NEW.id_animal;
END;
/

-- Prueba: registrar una adopcion y ver que el animal pasa a ADOPTADO
DECLARE
  v_id_animal NUMBER := 2;
BEGIN
  INSERT INTO adopcion (id_adopcion, id_animal, nombre_adoptante,
                        telefono_adoptante, fecha, monto)
  VALUES (seq_adopciones.NEXTVAL, v_id_animal, 'Maria Gonzalez',
          '955555555', SYSDATE, 23000);

  COMMIT;

  DBMS_OUTPUT.PUT_LINE('Animal ' || v_id_animal || ' -> ' ||
    (SELECT estado FROM animales WHERE id_animal = v_id_animal));
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('ERROR (esperado si el animal ya fue adoptado): ' || SQLERRM);
END;
/
