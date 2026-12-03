--CURSOR COMPLEJO + LOOP ANIDADO
DECLARE
    --cursor principal
    CURSOR c_empleados IS
        SELECT
            rut_empleado,
            nombre,
            apellido
        FROM empleado
        ORDER BY rut_empleado;


    --cursor parametrizado: gatos atendidos por empleado
    CURSOR c_gatos_empleado (p_rut_empleado NUMBER) IS
        SELECT DISTINCT
            g.id_gato,
            g.nombre,
            g.raza
        FROM gato g
        INNER JOIN cuidado c 
            ON g.id_gato = c.id_gato
        WHERE c.rut_empleado = p_rut_empleado
        ORDER BY g.id_gato;


    -- cursor parametrizado: cuidados de un gato realizados por un empleado específico
    CURSOR c_cuidados (p_rut_empleado NUMBER,p_id_gato NUMBER) IS
        SELECT
            tipo_cuidado,
            fecha_cuidado,
            observaciones
        FROM cuidado
        WHERE rut_empleado = p_rut_empleado
        AND id_gato = p_id_gato
        ORDER BY fecha_cuidado;

BEGIN
    -- LOOP 1: empleados
    FOR empleado_reg IN c_empleados LOOP
        DBMS_OUTPUT.PUT_LINE('EMPLEADO: ' ||empleado_reg.nombre || ' ' ||empleado_reg.apellido);
        DBMS_OUTPUT.PUT_LINE('--------------------------');
        -- LOOP 2: gatos atendidos por el empleado
        FOR gato_reg IN c_gatos_empleado(empleado_reg.rut_empleado) LOOP
            DBMS_OUTPUT.PUT_LINE('  GATO: ' ||gato_reg.nombre ||' (' || gato_reg.raza || ')');
            -- LOOP 3: cuidados del gato
            FOR cuidado_reg IN c_cuidados(
                empleado_reg.rut_empleado,
                gato_reg.id_gato
            ) LOOP
                DBMS_OUTPUT.PUT_LINE('      - ' ||cuidado_reg.tipo_cuidado ||' | ' ||TO_CHAR(cuidado_reg.fecha_cuidado,'DD-MM-YYYY'));
            END LOOP;
        END LOOP;
    END LOOP;
END;
/
