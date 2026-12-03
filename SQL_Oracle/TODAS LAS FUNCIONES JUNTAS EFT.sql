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

--FUNCION ALMACENADA CUIDADOS:
CREATE OR REPLACE FUNCTION cantidad_cuidados (
    p_id_gato NUMBER
)
RETURN NUMBER
IS
    v_cantidad NUMBER;
BEGIN

    SELECT COUNT(*)
    INTO v_cantidad
    FROM cuidado
    WHERE id_gato = p_id_gato;

    RETURN v_cantidad;

END;
/

SELECT
    nombre,
    cantidad_cuidados(id_gato) AS total_cuidados
FROM gato;

--PACKAGES
CREATE OR REPLACE PACKAGE pkg_refugio AS

    PROCEDURE registrar_cuidado (
        p_id_gato NUMBER,
        p_rut_empleado NUMBER,
        p_tipo_cuidado VARCHAR2,
        p_observaciones VARCHAR2
    );

    FUNCTION cantidad_cuidados (p_id_gato NUMBER)
    RETURN NUMBER;

END pkg_refugio;
/

CREATE OR REPLACE PACKAGE BODY pkg_refugio AS

    PROCEDURE registrar_cuidado (
        p_id_gato NUMBER,
        p_rut_empleado NUMBER,
        p_tipo_cuidado VARCHAR2,
        p_observaciones VARCHAR2
    )
    IS
    BEGIN
        INSERT INTO cuidado (
            id_gato,
            rut_empleado,
            fecha_cuidado,
            tipo_cuidado,
            observaciones
        )
        VALUES (
            p_id_gato,
            p_rut_empleado,
            SYSDATE,
            p_tipo_cuidado,
            p_observaciones
        );

        DBMS_OUTPUT.PUT_LINE('Cuidado registrado correctamente.');

    END registrar_cuidado;

    FUNCTION cantidad_cuidados (p_id_gato NUMBER)
    RETURN NUMBER
    IS
        v_cantidad NUMBER;
    BEGIN
        SELECT COUNT(*)
        INTO v_cantidad
        FROM cuidado
        WHERE id_gato = p_id_gato;

        RETURN v_cantidad;
    END cantidad_cuidados;
END pkg_refugio;
/

SELECT
    nombre,
    pkg_refugio.cantidad_cuidados(id_gato)
FROM gato;

--TRIGGER ADOPCION
CREATE OR REPLACE TRIGGER trg_actualizar_estado_adopcion
AFTER INSERT ON adopcion
FOR EACH ROW

BEGIN
    UPDATE gato
    SET estado = 'ADOPTADO'
    WHERE id_gato = :NEW.id_gato;
END;
/

INSERT INTO adopcion (
    id_adopcion,
    id_gato,
    nombre_adoptante,
    telefono_adoptante,
    fecha_adopcion
)
VALUES (
    2,
    6,
    'Maria Gonzalez',
    '955555555',
    SYSDATE
);

COMMIT;