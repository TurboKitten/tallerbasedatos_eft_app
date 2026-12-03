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
