--CURSOR EXPLICITO SIN PARAMETROS
DECLARE
    CURSOR c_gatos IS
        SELECT
            id_gato,
            nombre,
            raza,
            edad,
            estado
        FROM gato
        WHERE estado = 'DISPONIBLE'
        ORDER BY id_gato;

    v_gato c_gatos%ROWTYPE;
BEGIN

    DBMS_OUTPUT.PUT_LINE('GATOS DISPONIBLES');
    OPEN c_gatos;
    
    LOOP
        FETCH c_gatos INTO v_gato;
        EXIT WHEN c_gatos%NOTFOUND;
        DBMS_OUTPUT.PUT_LINE(
            'ID: ' || v_gato.id_gato || ' | Nombre: ' || v_gato.nombre || ' | Raza: ' || v_gato.raza || ' | Edad: ' || v_gato.edad);
    END LOOP;
    CLOSE c_gatos;
END;
/

--CURSOR EXPLICITO CON PARAMETROS
DECLARE
    CURSOR c_cuidados_empleado (p_rut_empleado NUMBER) IS
        SELECT
            c.id_cuidado,
            g.nombre AS gato,
            c.tipo_cuidado,
            c.fecha_cuidado
        FROM cuidado c
        INNER JOIN gato g
            ON c.id_gato = g.id_gato
        WHERE c.rut_empleado = p_rut_empleado
        ORDER BY c.fecha_cuidado;

    v_cuidado c_cuidados_empleado%ROWTYPE;
BEGIN
    DBMS_OUTPUT.PUT_LINE('CUIDADOS DE EMPLEADO "CAMILA"');

    OPEN c_cuidados_empleado(12345678);
    LOOP
        FETCH c_cuidados_empleado
        INTO v_cuidado;
        EXIT WHEN c_cuidados_empleado%NOTFOUND;
        DBMS_OUTPUT.PUT_LINE('Gato: ' || v_cuidado.gato ||' | Cuidado: ' || v_cuidado.tipo_cuidado ||' | Fecha: ' ||TO_CHAR(v_cuidado.fecha_cuidado, 'DD-MM-YYYY'));
    END LOOP;
    CLOSE c_cuidados_empleado;
END;
/
