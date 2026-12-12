SET SERVEROUTPUT ON;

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


    --cursor parametrizado: animales atendidos por empleado
    CURSOR c_animales_empleado (p_rut_empleado NUMBER) IS
        SELECT DISTINCT
            a.id_animal,
            a.nombre,
            a.animal
        FROM animales a
        INNER JOIN atencion at
            ON a.id_animal = at.id_animal
        WHERE at.rut_empleado = p_rut_empleado
        ORDER BY a.id_animal;


    -- cursor parametrizado: cuidados de un animal realizados por un empleado específico
    CURSOR c_cuidados (p_rut_empleado NUMBER, p_id_animal NUMBER) IS
        SELECT
            t.nombre AS tipo_cuidado,
            at.fecha AS fecha_cuidado,
            at.observaciones
        FROM atencion at
        INNER JOIN tipo_cuidado t
            ON at.id_cuidado = t.id_cuidado
        WHERE at.rut_empleado = p_rut_empleado
        AND at.id_animal = p_id_animal
        ORDER BY at.fecha;

BEGIN
    -- LOOP 1: empleados
    FOR empleado_reg IN c_empleados LOOP
        DBMS_OUTPUT.PUT_LINE('EMPLEADO: ' || empleado_reg.nombre || ' ' || empleado_reg.apellido);
        DBMS_OUTPUT.PUT_LINE('--------------------------');
        -- LOOP 2: animales atendidos por el empleado
        FOR animal_reg IN c_animales_empleado(empleado_reg.rut_empleado) LOOP
            DBMS_OUTPUT.PUT_LINE('  ANIMAL: ' || animal_reg.nombre || ' (' || animal_reg.animal || ')');
            -- LOOP 3: cuidados del animal
            FOR cuidado_reg IN c_cuidados(
                empleado_reg.rut_empleado,
                animal_reg.id_animal
            ) LOOP
                DBMS_OUTPUT.PUT_LINE('      - ' || cuidado_reg.tipo_cuidado || ' | ' || TO_CHAR(cuidado_reg.fecha_cuidado, 'DD-MM-YYYY'));
            END LOOP;
        END LOOP;
    END LOOP;
END;
/
