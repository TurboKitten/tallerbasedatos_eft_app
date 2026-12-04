--VARRAY
DECLARE
    TYPE tipos_cuidado IS VARRAY(10) OF VARCHAR2(50);
    v_cuidados tipos_cuidado := tipos_cuidado(
        'Alimentacion',
        'Limpieza',
        'Control veterinario',
        'Tratamiento',
        'Vacunacion',
        'Desparasitacion',
        'Esterilizacion',
        'Bano medicado',
        'Corte de unas',
        'Dieta especial'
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