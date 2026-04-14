-- ARCHIVO DE QUERIES PARA SISTEMA DE VENTAS DEL MINI MARKET

-- Reto NoSQL 

--1. Modificar tabla ventas (agregar JSONB)
ALTER TABLE ventas 
ADD COLUMN metadatos JSONB;
--2. Insertar registros con diferentes estructuras JSON
UPDATE ventas 
SET metadatos = '{"gps": "17.3935,-66.1570", "dispositivo": "Samsung A52"}'
WHERE id_venta = 1;

UPDATE ventas 
SET metadatos = '{"dispositivo": "iPhone 13", "nota": "Cliente frecuente"}'
WHERE id_venta = 2;

-- Insertamos una nueva venta con otro tipo de metadata
INSERT INTO ventas (fecha, id_cliente, id_sucursal, id_vendedor, metadatos)
VALUES ('2023-10-03', 3, 1, 1, '{"gps": "17.4000,-66.1500", "audio": "nota_voz_001.wav"}');
--3. Consulta de poder NoSQL sobre la tabla de ventas

-- Mostrar solo ventas que tengan GPS:

SELECT 
    id_venta,
    metadatos->>'gps' AS ubicacion
FROM ventas
WHERE metadatos ? 'gps';

-- Mostrar ventas que tengan dispositivo:

SELECT 
    id_venta,
    metadatos->>'dispositivo' AS dispositivo
FROM ventas
WHERE metadatos ? 'dispositivo';

-- Explicación corta (por si te preguntan en clase):

--->> extrae el valor como texto
--? verifica si existe la clave
--JSONB permite guardar datos distintos sin cambiar la estructura de la tabla

--1. Crear tabla documental (JSONB)
CREATE TABLE reporte_documental (
    id_reporte SERIAL PRIMARY KEY,
    data JSONB
);
--2. Volcar datos de la vista materializada a JSON
INSERT INTO reporte_documental (data)
SELECT jsonb_build_object(
    'sucursal', nombre,
    'total_recaudado', total_recaudado
)
FROM mvw_resumen_ventas_sucursal;
--3. Consulta del total desde JSON (esto simula una consulta tipo NoSQL)

-- Ver todo el contenido:

SELECT * FROM reporte_documental;

-- Obtener solo el total recaudado:

SELECT 
    id_reporte,
    data->>'total_recaudado' AS total
FROM reporte_documental;

-- Filtrar sucursal específica:

SELECT 
    data->>'sucursal' AS sucursal,
    data->>'total_recaudado' AS total
FROM reporte_documental
WHERE data->>'sucursal' = 'Sucursal Norte';


--4. Evolución del modelo: Híbrido Relacional + Documental

--1. Modificar la tabla para agregar relación
ALTER TABLE reporte_documental
ADD COLUMN id_sucursal INT;

ALTER TABLE reporte_documental
ADD CONSTRAINT fk_reporte_sucursal
FOREIGN KEY (id_sucursal)
REFERENCES sucursales(id_sucursal);
-- 2. Insertar datos correctamente enlazados

-- -- Ahora NO solo guardamos JSON, también la relación:

INSERT INTO reporte_documental (id_sucursal, data)
SELECT 
    s.id_sucursal,
    jsonb_build_object(
        'sucursal', s.nombre,
        'total_recaudado', SUM(dv.cantidad * p.precio)
    )
FROM sucursales s
JOIN ventas v ON s.id_sucursal = v.id_sucursal
JOIN detalle_ventas dv ON v.id_venta = dv.id_venta
JOIN productos p ON dv.id_producto = p.id_producto
GROUP BY s.id_sucursal, s.nombre;
-- 3. Consulta combinando JSON + la Relación
SELECT 
    r.id_reporte,
    s.nombre AS sucursal,
    r.data->>'total_recaudado' AS total
FROM reporte_documental r
JOIN sucursales s ON r.id_sucursal = s.id_sucursal;
