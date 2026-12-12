WITH WindowAggregates AS (
    -- Summarize five minutes of sensor data for each location.
    SELECT
        location,
        System.Timestamp() AS windowEnd,
        AVG(iceThicknessCm) AS avgIceThicknessCm,
        MIN(iceThicknessCm) AS minIceThicknessCm,
        MAX(iceThicknessCm) AS maxIceThicknessCm,
        AVG(surfaceTemperatureC) AS avgSurfaceTemperatureC,
        MIN(surfaceTemperatureC) AS minSurfaceTemperatureC,
        MAX(surfaceTemperatureC) AS maxSurfaceTemperatureC,
        MAX(snowAccumulationCm) AS maxSnowAccumulationCm,
        AVG(externalTemperatureC) AS avgExternalTemperatureC,
        COUNT(*) AS readingCount
    FROM [iot-rideau-canal-aryan] TIMESTAMP BY [timestamp]
    GROUP BY location, TumblingWindow(minute, 5)
),
ProcessedReadings AS (
    SELECT
        CONCAT(location, '-', CAST(windowEnd AS nvarchar(max))) AS id,
        location,
        windowEnd AS [timestamp],
        avgIceThicknessCm,
        minIceThicknessCm,
        maxIceThicknessCm,
        avgSurfaceTemperatureC,
        minSurfaceTemperatureC,
        maxSurfaceTemperatureC,
        maxSnowAccumulationCm,
        avgExternalTemperatureC,
        readingCount,
        CASE
            WHEN avgIceThicknessCm >= 30 AND avgSurfaceTemperatureC <= -2 THEN 'Safe'
            WHEN avgIceThicknessCm >= 25 AND avgSurfaceTemperatureC <= 0 THEN 'Caution'
            ELSE 'Unsafe'
        END AS safetyStatus
    FROM WindowAggregates
)

SELECT * INTO [cosmos-output] FROM ProcessedReadings;
SELECT * INTO [blob-output] FROM ProcessedReadings;