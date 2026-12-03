INSERT INTO EMPLEADO (
    RUT_EMPLEADO,
    NOMBRE,
    APELLIDO,
    CARGO,
    TELEFONO
)
VALUES (
    12345678,
    'Camila',
    'Soto',
    'Cuidadora',
    '912345678'
);


INSERT INTO EMPLEADO (
    RUT_EMPLEADO,
    NOMBRE,
    APELLIDO,
    CARGO,
    TELEFONO
)
VALUES (
    23456789,
    'Diego',
    'Morales',
    'Veterinario',
    '923456789'
);


INSERT INTO EMPLEADO (
    RUT_EMPLEADO,
    NOMBRE,
    APELLIDO,
    CARGO,
    TELEFONO
)
VALUES (
    34567890,
    'Valentina',
    'Rojas',
    'Administradora',
    '934567890'
);


INSERT INTO EMPLEADO (
    RUT_EMPLEADO,
    NOMBRE,
    APELLIDO,
    CARGO,
    TELEFONO
)
VALUES (
    45678901,
    'Sebastian',
    'Perez',
    'Cuidador',
    '945678901'
);

INSERT INTO GATO (
    ID_GATO,
    NOMBRE,
    RAZA,
    SEXO,
    EDAD,
    ESTADO
)
VALUES (
    SEQ_GATO.NEXTVAL,
    'Michi',
    'Domestico de pelo corto',
    'M',
    2,
    'DISPONIBLE'
);


INSERT INTO GATO (
    ID_GATO,
    NOMBRE,
    RAZA,
    SEXO,
    EDAD,
    ESTADO
)
VALUES (
    SEQ_GATO.NEXTVAL,
    'Luna',
    'Siames',
    'F',
    3,
    'DISPONIBLE'
);


INSERT INTO GATO (
    ID_GATO,
    NOMBRE,
    RAZA,
    SEXO,
    EDAD,
    ESTADO
)
VALUES (
    SEQ_GATO.NEXTVAL,
    'Simba',
    'Maine Coon',
    'M',
    5,
    'EN_TRATAMIENTO'
);


INSERT INTO GATO (
    ID_GATO,
    NOMBRE,
    RAZA,
    SEXO,
    EDAD,
    ESTADO
)
VALUES (
    SEQ_GATO.NEXTVAL,
    'Nala',
    'Persa',
    'F',
    4,
    'ADOPTADO'
);


INSERT INTO GATO (
    ID_GATO,
    NOMBRE,
    RAZA,
    SEXO,
    EDAD,
    ESTADO
)
VALUES (
    SEQ_GATO.NEXTVAL,
    'Oliver',
    'Domestico de pelo corto',
    'M',
    1,
    'DISPONIBLE'
);


INSERT INTO GATO (
    ID_GATO,
    NOMBRE,
    RAZA,
    SEXO,
    EDAD,
    ESTADO
)
VALUES (
    SEQ_GATO.NEXTVAL,
    'Cleo',
    'Angora',
    'F',
    2,
    'DISPONIBLE'
);


INSERT INTO GATO (
    ID_GATO,
    NOMBRE,
    RAZA,
    SEXO,
    EDAD,
    ESTADO
)
VALUES (
    SEQ_GATO.NEXTVAL,
    'Tigre',
    'Atigrado',
    'M',
    6,
    'EN_TRATAMIENTO'
);


INSERT INTO GATO (
    ID_GATO,
    NOMBRE,
    RAZA,
    SEXO,
    EDAD,
    ESTADO
)
VALUES (
    SEQ_GATO.NEXTVAL,
    'Mora',
    'Domestico de pelo corto',
    'F',
    1,
    'DISPONIBLE'
);


INSERT INTO CUIDADO (
    ID_CUIDADO,
    ID_GATO,
    RUT_EMPLEADO,
    FECHA_CUIDADO,
    TIPO_CUIDADO,
    OBSERVACIONES
)
VALUES (
    SEQ_CUIDADO.NEXTVAL,
    1,
    12345678,
    SYSDATE,
    'Alimentacion',
    'Alimentacion realizada correctamente'
);


INSERT INTO CUIDADO (
    ID_CUIDADO,
    ID_GATO,
    RUT_EMPLEADO,
    FECHA_CUIDADO,
    TIPO_CUIDADO,
    OBSERVACIONES
)
VALUES (
    SEQ_CUIDADO.NEXTVAL,
    1,
    23456789,
    SYSDATE,
    'Control veterinario',
    'Revision general'
);


INSERT INTO CUIDADO (
    ID_CUIDADO,
    ID_GATO,
    RUT_EMPLEADO,
    FECHA_CUIDADO,
    TIPO_CUIDADO,
    OBSERVACIONES
)
VALUES (
    SEQ_CUIDADO.NEXTVAL,
    2,
    12345678,
    SYSDATE,
    'Limpieza',
    'Limpieza del espacio del gato'
);


INSERT INTO CUIDADO (
    ID_CUIDADO,
    ID_GATO,
    RUT_EMPLEADO,
    FECHA_CUIDADO,
    TIPO_CUIDADO,
    OBSERVACIONES
)
VALUES (
    SEQ_CUIDADO.NEXTVAL,
    3,
    23456789,
    SYSDATE,
    'Tratamiento',
    'Administracion de medicamentos'
);


INSERT INTO CUIDADO (
    ID_CUIDADO,
    ID_GATO,
    RUT_EMPLEADO,
    FECHA_CUIDADO,
    TIPO_CUIDADO,
    OBSERVACIONES
)
VALUES (
    SEQ_CUIDADO.NEXTVAL,
    4,
    12345678,
    SYSDATE,
    'Alimentacion',
    'Alimentacion realizada correctamente'
);


INSERT INTO CUIDADO (
    ID_CUIDADO,
    ID_GATO,
    RUT_EMPLEADO,
    FECHA_CUIDADO,
    TIPO_CUIDADO,
    OBSERVACIONES
)
VALUES (
    SEQ_CUIDADO.NEXTVAL,
    5,
    45678901,
    SYSDATE,
    'Alimentacion',
    'Alimentacion realizada correctamente'
);


INSERT INTO CUIDADO (
    ID_CUIDADO,
    ID_GATO,
    RUT_EMPLEADO,
    FECHA_CUIDADO,
    TIPO_CUIDADO,
    OBSERVACIONES
)
VALUES (
    SEQ_CUIDADO.NEXTVAL,
    7,
    23456789,
    SYSDATE,
    'Control veterinario',
    'Control de rutina'
);


INSERT INTO CUIDADO (
    ID_CUIDADO,
    ID_GATO,
    RUT_EMPLEADO,
    FECHA_CUIDADO,
    TIPO_CUIDADO,
    OBSERVACIONES
)
VALUES (
    SEQ_CUIDADO.NEXTVAL,
    8,
    45678901,
    SYSDATE,
    'Limpieza',
    'Limpieza del espacio del gato'
);


INSERT INTO ADOPCION (
    ID_ADOPCION,
    ID_GATO,
    NOMBRE_ADOPTANTE,
    TELEFONO_ADOPTANTE,
    FECHA_ADOPCION
)
VALUES (
    SEQ_ADOPCION.NEXTVAL,
    4,
    'Juan Perez',
    '987654321',
    SYSDATE - 7
);