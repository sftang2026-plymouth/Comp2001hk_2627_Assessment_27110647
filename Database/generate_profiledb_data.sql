USE ProfileDB;
GO

DECLARE @GraceAT VARCHAR(256);
DECLARE @GraceRT VARCHAR(256);
DECLARE @TimAT VARCHAR(256);
DECLARE @TimRT VARCHAR(256);
DECLARE @AdaAT VARCHAR(256);
DECLARE @AdaRT VARCHAR(256);

EXEC CW1.usp_register 
    @Username = "Grace Hopper",
    @ApiPassword = "ISAD123!",
    @OutputAccessToken = @GraceAT OUTPUT,
    @OutputRefreshToken = @GraceRT OUTPUT;

EXEC CW1.usp_register 
    @Username = "Tim Berners-Lee",
    @ApiPassword = "COMP2001!",
    @OutputAccessToken = @TimAT OUTPUT,
    @OutputRefreshToken = @TimRT OUTPUT;

EXEC CW1.usp_register 
    @Username = "Ada Lovelace",
    @ApiPassword = "insecurePassword",
    @OutputAccessToken = @AdaAT OUTPUT,
    @OutputRefreshToken = @AdaRT OUTPUT;

EXEC CW1.usp_update_profile
    @AccessToken = @GraceAT,
    @RefreshToken = @GraceRT,
    @CountryCode = null,
    @LanguageCode = null,
    @Email = "grace@plymouth.ac.uk",
    @ProfilePic = null,
    @OutputAccessToken = @GraceAT OUTPUT,
    @OutputRefreshToken = @GraceRT OUTPUT;

EXEC CW1.usp_update_profile
    @AccessToken = @TimAT,
    @RefreshToken = @TimRT,
    @CountryCode = null,
    @LanguageCode = null,
    @Email = "tim@plymouth.ac.uk",
    @ProfilePic = null,
    @OutputAccessToken = @TimAT OUTPUT,
    @OutputRefreshToken = @TimRT OUTPUT;

EXEC CW1.usp_update_profile
    @AccessToken = @AdaAT,
    @RefreshToken = @AdaRT,
    @CountryCode = null,
    @LanguageCode = null,
    @Email = "ada@plymouth.ac.uk",
    @ProfilePic = null,
    @OutputAccessToken = @AdaAT OUTPUT,
    @OutputRefreshToken = @AdaRT OUTPUT;