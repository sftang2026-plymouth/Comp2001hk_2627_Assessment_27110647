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

UPDATE ProfileDB.CW1.users SET 
    user_role = 'admin'
    WHERE id = 1;



DECLARE @GraceP AS CW1.PreferenceList;
DECLARE @TimP AS CW1.PreferenceList;
DECLARE @AdaP AS CW1.PreferenceList;

INSERT INTO @GraceP
VALUES ('run'), ('solo'), ('hill'), ('street');
INSERT INTO @TimP
VALUES ('hike'), ('dive'), ('couple'), ('street'), ('beach');
INSERT INTO @AdaP
VALUES ('hike'), ('pet'), ('clan'), ('park'), ('heritage');

EXEC CW1.usp_update_preference
    @GraceAT,
    @GraceRT,
    @GraceP,
    @OutputAccessToken = @GraceAT OUTPUT,
    @OutputRefreshToken = @GraceRT OUTPUT;

EXEC CW1.usp_update_preference
    @AccessToken = @TimAT,
    @RefreshToken = @TimRT,
    @UserPreferences = @TimP,
    @OutputAccessToken = @TimAT OUTPUT,
    @OutputRefreshToken = @TimRT OUTPUT;

EXEC CW1.usp_update_preference
    @AccessToken = @AdaAT,
    @RefreshToken = @AdaRT,
    @UserPreferences = @AdaP,
    @OutputAccessToken = @AdaAT OUTPUT,
    @OutputRefreshToken = @AdaRT OUTPUT;


