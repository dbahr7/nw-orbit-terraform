# mssql_datadog module
Include this module for MS SQL RDS instances that we want datadog to collect SQL level metrics on.

## initial setup
Reference: https://docs.datadoghq.com/database_monitoring/setup_sql_server/rds/

To push a new image to the repo, follow the login/push commands in the ECR UI:

1. Sign in to the AWS account to push the image to
2. Navigate to ECR > Private registry > Repositories
3. Select the radio button for nw-orbit-datadog-dbm
4. Click "View push commands"
5. Run the commands
   - Specify the platform when running the build command

      ```sh
      docker build --platform linux/arm64 -t nw-orbit-datadog-dbm .
      ```

Execute the following to create a database user for the agent. The password should be stored in SSM Parameter Store as `DD_DATABASE_PASSWORD` with the appropriate prefix; search for `parameter_store_prefix` in the repo or look at other params in the target environment.

```tsql
USE [master];
CREATE LOGIN datadog WITH PASSWORD = '';
GO

USE [master];
GRANT VIEW SERVER STATE   TO datadog;
GRANT VIEW ANY DEFINITION TO datadog;
GO

USE [msdb];
CREATE USER datadog FOR LOGIN datadog;
GRANT SELECT ON dbo.sysjobs        TO datadog;
GRANT SELECT ON dbo.sysjobhistory  TO datadog;
GRANT SELECT ON dbo.sysjobactivity TO datadog;
GO

USE [OrbitCore];
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = 'datadog')
    CREATE USER datadog FOR LOGIN datadog;
GO

USE [OrbitCoreSystemConfiguration];
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = 'datadog')
    CREATE USER datadog FOR LOGIN datadog;
GO

USE [OrbitCoreArchive];
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = 'datadog')
    CREATE USER datadog FOR LOGIN datadog;
GO
```
