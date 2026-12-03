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