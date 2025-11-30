-- realizado por Lisbeth Bilbao
/* =========================================================
   CASO 1: REPORTERÍA DE ASESORÍAS
   - Profesionales con asesorías en Banca (3) y Retail (4)
   - Usa: JOINS, SUBCONSULTAS y OPERADOR SET (INTERSECT)
   - Resultados con montos redondeados y formateados
   ========================================================= */

SELECT
       -- ID del profesional 
       p.id_profesional AS ID,

       -- Nombre completo: APPATERNO + APMATERNO + NOMBRE 
       p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre  AS PROFESIONAL,

       -- Cantidad de asesorías en Banca (sector 3) 
       b.nro_asesoria_banca  AS "NRO ASESORIA BANCA",

       -- Monto total de honorarios en Banca, redondeado y formateado 
       TO_CHAR(b.monto_total_banca,
               '$999G999G999G999',
               'NLS_NUMERIC_CHARACTERS='',.''')  AS "MONTO_TOTAL_BANCA",

       -- Cantidad de asesorías en Retail (sector 4) 
       r.nro_asesoria_retail  AS "NRO ASESORIA RETAIL",

       -- Monto total de honorarios en Retail, redondeado y formateado 
       TO_CHAR(r.monto_total_retail,
               '$999G999G999G999',
               'NLS_NUMERIC_CHARACTERS='',.''')  AS "MONTO_TOTAL_RETAIL",

       -- Total de asesorías (Banca + Retail) 
       (b.nro_asesoria_banca + r.nro_asesoria_retail) AS "TOTAL ASESORIAS",

       -- Total de honorarios (Banca + Retail), formateado 
       TO_CHAR( b.monto_total_banca + r.monto_total_retail,
               '$999G999G999G999',
               'NLS_NUMERIC_CHARACTERS='',.''')  AS "TOTAL HONORARIOS"

FROM   profesional p

       /* ---------------------------------------------------
          Subconsulta B: asesorías de Banca (sector = 3)
          - Cuenta asesorías por profesional
          - Suma honorarios y los redondea
          --------------------------------------------------- */
       JOIN (
              SELECT a.id_profesional,
                     COUNT(*)                        AS nro_asesoria_banca,
                     ROUND(SUM(NVL(a.honorario,0))) AS monto_total_banca
              FROM   asesoria a
                     JOIN empresa e
                       ON a.cod_empresa = e.cod_empresa
              WHERE  e.cod_sector = 3       -- Banca
              GROUP BY a.id_profesional
            ) b
         ON p.id_profesional = b.id_profesional

       /* ---------------------------------------------------
          Subconsulta R: asesorías de Retail (sector = 4)
          - Cuenta asesorías por profesional
          - Suma honorarios y los redondea
          --------------------------------------------------- */
       JOIN (
              SELECT a.id_profesional,
                     COUNT(*)                        AS nro_asesoria_retail,
                     ROUND(SUM(NVL(a.honorario,0))) AS monto_total_retail
              FROM   asesoria a
                     JOIN empresa e
                       ON a.cod_empresa = e.cod_empresa
              WHERE  e.cod_sector = 4       -- Retail
              GROUP BY a.id_profesional
            ) r
         ON p.id_profesional = r.id_profesional

/* ----------------------------------------------------------
   Filtro de profesionales:
   - Solo aquellos que tienen asesorías en Banca Y en Retail
   - Se obtiene con un INTERSECT entre ambos sectores
   ---------------------------------------------------------- */
WHERE  p.id_profesional IN (
          SELECT id_profesional
          FROM (
                 SELECT a.id_profesional
                 FROM   asesoria a
                        JOIN empresa e
                          ON a.cod_empresa = e.cod_empresa
                 WHERE  e.cod_sector = 3      -- Banca

                 INTERSECT

                 SELECT a.id_profesional
                 FROM   asesoria a
                        JOIN empresa e
                          ON a.cod_empresa = e.cod_empresa
                 WHERE  e.cod_sector = 4      -- Retail
               )
       )

-- Orden final por ID, igual a la figura del enunciado 
ORDER BY p.id_profesional;



/* =========================================================
 CASO 2: RESUMEN DE HONORARIOS
     - Crea y llena una tabla llamada REPORTE_MES
     - Mes considerado: ABRIL del año pasado (paramétrico)
     - Incluye: DDL, JOINS, funciones SQL, grupos, restricción
     - Debe replicar la Figura 3 del enunciado
   ========================================================= */

-- Eliminamos la tabla si ya existe.

DROP TABLE reporte_mes CASCADE CONSTRAINTS;
-- ---------------------------------------------------------
-- Creacion de tabla REPORTE_MES usando CREATE TABLE AS SELECT
--  El SELECT ya incluye toda la lógica de cálculo pedida
-- ---------------------------------------------------------
CREATE TABLE reporte_mes AS
SELECT
       -- ID del profesional 
       p.id_profesional  AS ID_PROF,

      -- Nombre completo concatenado 
       p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre  AS NOMBRE_COMPLETO,

      -- Nombre de la profesión según la tabla PROFESION 
       pr.nombre_profesion   AS NOMBRE_PROFESION,

       -- Comuna del profesional según la tabla COMUNA 
       c.nom_comuna  AS NOM_COMUNA,

       -- Cantidad de asesorías finalizadas en Abril del año pasado 
       COUNT(*) AS NRO_ASESORIAS,

       -- Total de honorarios redondeados 
       ROUND(SUM(NVL(a.honorario,0)))  AS MONTO_TOTAL_HONORARIOS,

       -- Honorario promedio redondeado 
       ROUND(AVG(NVL(a.honorario,0)))  AS PROMEDIO_HONORARIO,

       -- Honorario mínimo y máximo 
       MIN(NVL(a.honorario,0))  AS HONORARIO_MINIMO,
       MAX(NVL(a.honorario,0))  AS HONORARIO_MAXIMO

FROM   profesional p

       -- JOINS necesarios 
       JOIN profesion pr
         ON p.cod_profesion = pr.cod_profesion
       JOIN comuna c
         ON p.cod_comuna = c.cod_comuna
       JOIN asesoria a
         ON p.id_profesional = a.id_profesional

/* ---------------------------------------------------------
 Filtro paramétrico:
   - Mes = 4 (abril)
   - Año = año pasado con respecto a SYSDATE
 Esto evita usar fechas fijas y cumple con lo pedido.
 ---------------------------------------------------------*/ 
WHERE  EXTRACT(MONTH FROM a.fin_asesoria) = 4
  AND  EXTRACT(YEAR  FROM a.fin_asesoria) =
       EXTRACT(YEAR FROM ADD_MONTHS(SYSDATE, -12))

-- Se agrupa por toda la información no agregada 
GROUP BY p.id_profesional,
         p.appaterno, p.apmaterno, p.nombre,
         pr.nombre_profesion,
         c.nom_comuna;

-- ---------------------------------------------------------
-- Consulta final del reporte ordenada por ID,
-- exactamente igual a la Figura 3.
-- --------------------------------------------------------- 
SELECT *
FROM   reporte_mes
ORDER BY id_prof;


/* =========================================================
   CASO 3: PROCESO DE CÁLCULO Y MODIFICACIÓN DE HONORARIOS
   - Calcular total de honorarios por profesional en MARZO
     del AÑO PASADO (parámetro = SYSDATE - 12 meses)
   - Si el total < 1.000.000, aumento 10%
   - Si el total >= 1.000.000, aumento 15%
   - Mostrar reporte ANTES y DESPUÉS de la actualización

   ========================================================= */


/* =========================================================
    1) REPORTE ANTES DE LA MODIFICACIÓN
 =========================================================*/ 
SELECT
       -- Total de honorarios en marzo del año pasado 
       ROUND(SUM(NVL(a.honorario,0))) AS HONORARIO,

       -- ID del profesional 
       p.id_profesional AS ID_PROFESIONAL,

       -- RUN del profesional  
       p.numrun_prof AS "NUMRUM_PROF",

       -- Sueldo actual ANTES de aplicar el aumento 
       p.sueldo  AS SUELDO
FROM   profesional p
       JOIN asesoria a
         ON p.id_profesional = a.id_profesional
         
-- Marzo del año pasado, cálculo paramétrico 
WHERE  EXTRACT(MONTH FROM a.fin_asesoria) = 3
  AND  EXTRACT(YEAR  FROM a.fin_asesoria) =
       EXTRACT(YEAR FROM ADD_MONTHS(SYSDATE, -12))
GROUP BY p.id_profesional, p.numrun_prof, p.sueldo
ORDER BY p.id_profesional;

/* =========================================================
   2) ACTUALIZACIÓN DE SUELDOS SEGÚN REGLAS
      - Incremento del 10% o 15% según total de honorarios
      - Solo aplica a profesionales con asesorías en marzo
   ========================================================= */
UPDATE profesional p
SET    sueldo =
       ROUND(
         CASE
           /* ---------------------------------------------
              Caso 1: total de honorarios < 1.000.000
                  - aumento del 10%
              --------------------------------------------- */
           WHEN (SELECT SUM(NVL(a.honorario,0))
                 FROM   asesoria a
                 WHERE  a.id_profesional = p.id_profesional
                   AND  EXTRACT(MONTH FROM a.fin_asesoria) = 3
                   AND  EXTRACT(YEAR  FROM a.fin_asesoria) =
                        EXTRACT(YEAR FROM ADD_MONTHS(SYSDATE,-12))
                ) < 1000000
           THEN p.sueldo * 1.10

           /* ---------------------------------------------
              Caso 2: total de honorarios >= 1.000.000
                  - aumento del 15%
              --------------------------------------------- */
           WHEN (SELECT SUM(NVL(a.honorario,0))
                 FROM   asesoria a
                 WHERE  a.id_profesional = p.id_profesional
                   AND  EXTRACT(MONTH FROM a.fin_asesoria) = 3
                   AND  EXTRACT(YEAR  FROM a.fin_asesoria) =
                        EXTRACT(YEAR FROM ADD_MONTHS(SYSDATE,-12))
                ) >= 1000000
           THEN p.sueldo * 1.15

           -- Si no tiene asesorías ese mes, sueldo queda sin cambios 
           ELSE p.sueldo
         END
       )

-- Se actualizan SOLO los profesionales con asesorías en marzo del año pasado 
WHERE  p.id_profesional IN (
          SELECT a.id_profesional
          FROM   asesoria a
          WHERE  EXTRACT(MONTH FROM a.fin_asesoria) = 3
            AND  EXTRACT(YEAR  FROM a.fin_asesoria) =
                 EXTRACT(YEAR FROM ADD_MONTHS(SYSDATE, -12))
          GROUP BY a.id_profesional
       );

/* =========================================================
   3) REPORTE DESPUÉS DE LA MODIFICACIÓN
   ========================================================= */
SELECT
       ROUND(SUM(NVL(a.honorario,0))) AS HONORARIO,
       p.id_profesional               AS ID_PROFESIONAL,
       p.numrun_prof                  AS "NUMRUM_PROF",
       p.sueldo                       AS SUELDO    -- Ya actualizado
FROM   profesional p
       JOIN asesoria a
         ON p.id_profesional = a.id_profesional
WHERE  EXTRACT(MONTH FROM a.fin_asesoria) = 3
  AND  EXTRACT(YEAR  FROM a.fin_asesoria) =
       EXTRACT(YEAR FROM ADD_MONTHS(SYSDATE, -12))
GROUP BY p.id_profesional, p.numrun_prof, p.sueldo
ORDER BY p.id_profesional;


/* =========================================================
   4) CONFIRMAR LOS CAMBIOS
      - COMMIT guarda permanentemente los sueldos actualizados
   ========================================================= */
COMMIT;