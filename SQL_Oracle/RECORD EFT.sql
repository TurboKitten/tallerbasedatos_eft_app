--RECORD
DECLARE
    TYPE animal_record IS RECORD (
        id_animal     animales.id_animal%TYPE,
        nombre        animales.nombre%TYPE,
        animal        animales.animal%TYPE,
        edad          animales.edad%TYPE,
        estado        animales.estado%TYPE
    );

    v_animal  animal_record;

BEGIN
    SELECT
        id_animal,
        nombre,
        animal,
        edad,
        estado
    INTO v_animal
    FROM animales
    WHERE id_animal = 1;
    DBMS_OUTPUT.PUT_LINE('Informacion del animal:');
    DBMS_OUTPUT.PUT_LINE('ID: ' || v_animal.id_animal);
    DBMS_OUTPUT.PUT_LINE('Nombre: ' || v_animal.nombre);
    DBMS_OUTPUT.PUT_LINE('Tipo: ' || v_animal.animal);
    DBMS_OUTPUT.PUT_LINE('Edad: ' || v_animal.edad || ' años');
    DBMS_OUTPUT.PUT_LINE('Estado: ' || v_animal.estado);
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20010, 'No existe un animal con ese ID');
END;
/
