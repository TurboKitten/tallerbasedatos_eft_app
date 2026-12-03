--EJEMPLO EXCEPCION:
DECLARE
    v_nombre gato.nombre%TYPE;
BEGIN
    SELECT nombre
    INTO v_nombre
    FROM gato;
    DBMS_OUTPUT.PUT_LINE('Gato: ' || v_nombre);
    
EXCEPTION
    WHEN TOO_MANY_ROWS THEN
        DBMS_OUTPUT.PUT_LINE('ERROR: La consulta devolvio más de un gato.');
END;
/

--EXCEPCION USUARIO ADOPCION:
DECLARE

    v_estado gato.estado%TYPE;
    e_gato_no_disponible EXCEPTION;

BEGIN
    SELECT estado
    INTO v_estado
    FROM gato
    WHERE id_gato = 4;

    IF v_estado != 'DISPONIBLE' THEN
        RAISE e_gato_no_disponible;
    END IF;

    DBMS_OUTPUT.PUT_LINE('El gato puede ser adoptado.');

EXCEPTION
    WHEN e_gato_no_disponible THEN
        DBMS_OUTPUT.PUT_LINE('ERROR: El gato no esta disponible para adopcion.');
END;
/
