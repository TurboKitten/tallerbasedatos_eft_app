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

    v_estado animales.estado%TYPE;
    e_animal_no_disponible EXCEPTION;

BEGIN
    SELECT estado
    INTO v_estado
    FROM animales
    WHERE id_animal = 4;

    IF v_estado != 'DISPONIBLE' THEN
        RAISE e_animal_no_disponible;
    END IF;

    DBMS_OUTPUT.PUT_LINE('El animal puede ser adoptado.');

EXCEPTION
    WHEN e_animal_no_disponible THEN
        RAISE_APPLICATION_ERROR(-20015,
            'El animal no esta disponible para adopcion (estado: ' || v_estado || ')');
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20010, 'No existe un animal con ese ID');
END;
/
