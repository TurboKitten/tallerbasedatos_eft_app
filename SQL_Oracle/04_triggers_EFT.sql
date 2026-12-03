-- =====================================================
-- EFT - Taller de Base de Datos 003D
-- Diego Garrido / Matias Duncker
-- 04: TRIGGERS (4)
--
--   1. trg_actualizar_estado_adopcion
--      AFTER INSERT, A NIVEL DE FILA
--      -> ACTUALIZA animales.estado, ELIMINA solicitudes de
--         lista_espera y registra en bitacora
--   2. trg_validar_estado_animal
--      BEFORE UPDATE, A NIVEL DE FILA
--      -> VALIDA transiciones de estado
--   3. trg_total_compra
--      AFTER INSERT/UPDATE/DELETE, A NIVEL DE FILA
--      -> ACTUALIZA el total de la compra padre
--   4. trg_proteger_adopciones
--      BEFORE DELETE, A NIVEL DE SENTENCIA
--      -> Bloquea cualquier DELETE sobre adopcion
-- =====================================================

SET SERVEROUTPUT ON;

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
-- 2. TRIGGER BEFORE (validacion)
--    BEFORE UPDATE OF estado ON animales, POR FILA
--    Reglas de negocio:
--      - Una adopcion NO se puede revertir
--        (ADOPTADO -> cualquier otro estado esta prohibido)
--      - El estado nuevo debe ser uno valido
--        (ademas del CHECK que ya tiene la tabla)
-- =====================================================

CREATE OR REPLACE TRIGGER trg_validar_estado_animal
BEFORE UPDATE OF estado ON animales
FOR EACH ROW
BEGIN
  -- 1. No se puede revertir una adopcion
  IF :OLD.estado = 'ADOPTADO' AND :NEW.estado <> 'ADOPTADO' THEN
    RAISE_APPLICATION_ERROR(-20040,
      'El animal ' || :OLD.id_animal || ' ya fue adoptado: ' ||
      'no se puede volver a poner en ' || :NEW.estado);
  END IF;

  -- 2. El estado nuevo debe ser valido
  IF :NEW.estado NOT IN ('DISPONIBLE', 'EN_TRATAMIENTO',
                         'EN_RECUPERACION', 'ADOPTADO') THEN
    RAISE_APPLICATION_ERROR(-20041,
      'Estado invalido: ' || :NEW.estado);
  END IF;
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

-- =====================================================
-- 4. TRIGGER A NIVEL DE SENTENCIA (sin FOR EACH ROW)
--    BEFORE DELETE ON adopcion
--    Regla de negocio: las adopciones son informacion
--    historica y no se puede eliminar con DELETE.
--    Al ser de SENTENCIA, controla la operacion completa
--    (no fila por fila) y no usa :OLD ni :NEW.
-- =====================================================

CREATE OR REPLACE TRIGGER trg_proteger_adopciones
BEFORE DELETE ON adopcion
BEGIN
  RAISE_APPLICATION_ERROR(-20042,
    'Las adopciones no pueden eliminarse: son informacion historica del refugio');
END;
/
