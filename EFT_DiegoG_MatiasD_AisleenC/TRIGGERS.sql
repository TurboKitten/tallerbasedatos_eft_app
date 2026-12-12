-- =====================================================
-- 1. TRIGGER DE ACTUALIZACION (y eliminacion en cascada)
--    AFTER INSERT ON adopcion, POR FILA
--    Al crear una adopcion:
--      a) ACTUALIZA el animal a ADOPTADO
--      b) ELIMINA las solicitudes de ese animal en la
--         lista de espera (ya no se necesita seguir buscando)
--      c) Deja el registro en bitacora
-- =====================================================

CREATE OR REPLACE TRIGGER trg_actualizar_estado_adopcion
AFTER INSERT ON adopcion
FOR EACH ROW
BEGIN
  -- a) actualiza el estado del animal
  UPDATE animales
  SET estado = 'ADOPTADO'
  WHERE id_animal = :NEW.id_animal;

  -- b) elimina las solicitudes pendientes de ese animal
  DELETE FROM lista_espera
  WHERE id_animal = :NEW.id_animal;

  -- c) registro en bitacora
  INSERT INTO bitacora (id_bitacora, tabla, accion, detalle)
  VALUES (seq_bitacora.NEXTVAL, 'ADOPCION', 'INSERT',
          'Animal ' || :NEW.id_animal || ' adoptado por ' ||
          :NEW.nombre_adoptante || ' (fono ' || :NEW.telefono_adoptante ||
          ') por $' || :NEW.monto);
END;
/

-- =====================================================
-- 3. TRIGGER DE ACTUALIZACION CON LOGICA DE DELETE
--    AFTER INSERT OR UPDATE OR DELETE ON detalle_compra,
--    POR FILA
--    Mantiene siempre actualizado compras.total:
--      INSERT  -> suma el nuevo detalle
--      DELETE  -> resta el detalle eliminado
--      UPDATE  -> resta el valor antiguo y suma el nuevo
-- =====================================================

CREATE OR REPLACE TRIGGER trg_total_compra
AFTER INSERT OR UPDATE OR DELETE ON detalle_compra
FOR EACH ROW
BEGIN
  IF INSERTING THEN
    UPDATE compras
    SET total = NVL(total, 0) + (:NEW.cantidad * :NEW.precio_unitario)
    WHERE id_compra = :NEW.id_compra;

  ELSIF DELETING THEN
    UPDATE compras
    SET total = NVL(total, 0) - (:OLD.cantidad * :OLD.precio_unitario)
    WHERE id_compra = :OLD.id_compra;

  ELSIF UPDATING THEN
    -- resta el valor antiguo
    UPDATE compras
    SET total = NVL(total, 0) - (:OLD.cantidad * :OLD.precio_unitario)
    WHERE id_compra = :OLD.id_compra;

    -- suma el valor nuevo
    UPDATE compras
    SET total = NVL(total, 0) + (:NEW.cantidad * :NEW.precio_unitario)
    WHERE id_compra = :NEW.id_compra;
  END IF;
END;
/
