--VARRAY
DECLARE
    TYPE tipos_cuidado IS VARRAY(5) OF VARCHAR2(50);
    v_cuidados tipos_cuidado := tipos_cuidado(
        'Alimentacion',
        'Limpieza',
        'Control veterinario',
        'Tratamiento',
        'Vacunacion'
    );
BEGIN
    DBMS_OUTPUT.PUT_LINE('TIPOS DE CUIDADO');
    FOR i IN 1..v_cuidados.COUNT LOOP
        DBMS_OUTPUT.PUT_LINE(
            i || '. ' || v_cuidados(i)
        );
    END LOOP;
END;
/