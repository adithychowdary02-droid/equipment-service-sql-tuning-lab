/*
    00_create_database.sql
    Creates the lab database if it does not already exist.
*/
IF DB_ID(N'EquipmentServiceTuningLab') IS NULL
BEGIN
    CREATE DATABASE EquipmentServiceTuningLab;
END;
GO

USE EquipmentServiceTuningLab;
GO
