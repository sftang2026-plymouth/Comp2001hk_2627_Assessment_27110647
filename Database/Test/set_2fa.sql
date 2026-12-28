USE ProfileDB;
GO

DECLARE @Username VARCHAR(50) = 'Test2';
DECLARE @ApiPassword VARCHAR(MAX) = 'A1D324F0C0231EE21AB232FEE--';
DECLARE @OutputAccessToken VARCHAR(256);
DECLARE @OutputRefreshToken VARCHAR(256);
DECLARE @twoFASecret VARCHAR(MAX) = 'NWTG4YZZH5IIQLAJPGADLT4NDRXBZ7ZA';
DECLARE @RecoveryCode VARCHAR(MAX) = 'c29mdHJlbWFya2FibGV0aHlhdGVmcmVlZG9tcGVyaW9kZHJpbmtjcmFja3BhcmFsbGU=';

EXEC CW1.usp_login
    @Username = @Username,
    @ApiPassword = @ApiPassword,
    @OutputAccessToken = @OutputAccessToken OUTPUT,
    @OutputRefreshToken = @OutputRefreshToken OUTPUT;

Select id, twofa_totp_secret, twofa_recovery_codes From ProfileDB.CW1.users 
Where id = (Select user_id from ProfileDB.CW1.user_username where username like @Username);

EXEC CW1.usp_set_twofa
    @AccessToken = @OutputAccessToken,
    @RefreshToken = @OutputRefreshToken,
    @TotpSecret = @twoFASecret,
    @RecoveryCode = @RecoveryCode,
    @OutputAccessToken = @OutputAccessToken OUTPUT,
    @OutputRefreshToken = @OutputRefreshToken OUTPUT;
    
Select id, twofa_totp_secret, twofa_recovery_codes From ProfileDB.CW1.users 
Where id = (Select user_id from ProfileDB.CW1.user_username where username like @Username);