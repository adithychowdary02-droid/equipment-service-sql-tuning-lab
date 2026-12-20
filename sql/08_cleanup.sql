/*
    08_cleanup.sql
    Drops the lab database. Run manually when you are done.
*/
USE master;
GO

IF DB_ID(N'EquipmentServiceTuningLab') IS NOT NULL
BEGIN
    ALTER DATABASE EquipmentServiceTuningLab SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE EquipmentServiceTuningLab;
END;
GO
