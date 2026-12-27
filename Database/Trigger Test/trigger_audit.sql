Select * from ProfileDB.CW1.user_audit_log;

DECLARE @Username VARCHAR(50) = 'Audit Test';
DECLARE @ApiPassword VARCHAR(MAX) = 'enhancedPassword';
DECLARE @OutputAccessToken VARCHAR(256);
DECLARE @OutputRefreshToken VARCHAR(256);

EXEC CW1.usp_register
    @Username = @Username,
    @ApiPassword = @ApiPassword,
    @OutputAccessToken = @OutputAccessToken OUTPUT,
    @OutputRefreshToken = @OutputRefreshToken OUTPUT;


UPDATE target SET 
    target.user_role = 'admin'
    FROM ProfileDB.CW1.users target
    OUTER APPLY (
            SELECT TOP 1 n.username
            FROM ProfileDB.CW1.user_username n 
            WHERE target.id = n.user_id
            ORDER BY n.create_at DESC
        ) u
    WHERE u.username = @Username;

Select * from ProfileDB.CW1.user_audit_log;