Config = {}

-- Welche ESX Gruppen dürfen /givecar benutzen?
-- Typisch: superadmin, admin, mod
Config.AllowedGroups = {
    superadmin = true,
    admin = true
}

-- Wenn true: Admin bekommt das Fahrzeug nicht gespawnt zum Fahren,
-- sondern nur kurz unsichtbar erzeugt um Properties zu lesen (empfohlen).
Config.SpawnHiddenForProps = true

-- Kennzeichen-Länge (max. sinnvoll 8)
Config.PlateLength = 8
