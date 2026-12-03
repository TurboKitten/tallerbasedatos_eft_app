--RECORD
DECLARE
    TYPE gato_record IS RECORD (
        id_gato gato.id_gato%TYPE,
        nombre gato.nombre%TYPE,
        raza gato.raza%TYPE,
        edad gato.edad%TYPE,
        estado gato.estado%TYPE
    );

    v_gato  gato_record;

BEGIN
    SELECT
        id_gato,
        nombre,
        raza,
        edad,
        estado
    INTO v_gato
    FROM gato
    WHERE id_gato = 1;
    DBMS_OUTPUT.PUT_LINE('Informacion de gato:');
    DBMS_OUTPUT.PUT_LINE('ID: ' || v_gato.id_gato);
    DBMS_OUTPUT.PUT_LINE('Nombre: ' || v_gato.nombre);
    DBMS_OUTPUT.PUT_LINE('Raza: ' || v_gato.raza);
    DBMS_OUTPUT.PUT_LINE('Edad: ' || v_gato.edad || ' años');
    DBMS_OUTPUT.PUT_LINE('Estado: ' || v_gato.estado);
END;
/
