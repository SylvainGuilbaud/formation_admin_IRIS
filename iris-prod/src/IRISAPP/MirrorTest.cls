/// Test de bascule de miroir : insertion horodatée dans ^MIRRORTEST avec $SYSTEM
Class IRISAPP.MirrorTest
{

/// Insère ^MIRRORTEST(n) = "horodatage|$SYSTEM" et retourne n
ClassMethod Insert() As %Integer
{
    Set n = $Increment(^MIRRORTEST)
    Set ts = $ZDateTime($NOW(), 3, 1, 3), sys = $System
    Set ^MIRRORTEST(n) = ts_"|"_sys
    // vrai INSERT INTO dans la table "Order" (mot réservé SQL => identifiant délimité)
    Set rs = ##class(%SQL.Statement).%ExecDirect(, "INSERT INTO ""Order"" (TS, ServerName) VALUES (?, ?)", ts, sys)
    If rs.%SQLCODE < 0 Throw ##class(%Exception.SQL).CreateFromSQLCODE(rs.%SQLCODE, rs.%Message)
    Quit n
}

/// Crée la table "Order" (TS = horodatage, ServerName = $SYSTEM) si elle n'existe pas
ClassMethod CreateTable()
{
    Set rs = ##class(%SQL.Statement).%ExecDirect(, "CREATE TABLE ""Order"" (TS VARCHAR(23), ServerName VARCHAR(100))")
    If (rs.%SQLCODE < 0) && (rs.%SQLCODE '= -201) Throw ##class(%Exception.SQL).CreateFromSQLCODE(rs.%SQLCODE, rs.%Message)
}

/// Pour exécution en ligne de commande : écrit "n|horodatage|$SYSTEM" (ou NOTPRIMARY)
ClassMethod Run()
{
    If '$SYSTEM.Mirror.IsPrimary() {
        Write "NOTPRIMARY"
        Quit
    }
    Set n = ..Insert()
    Write n_"|"_^MIRRORTEST(n)
}

/// Écrit "ServerName|nb" pour chaque serveur présent dans la table "Order"
ClassMethod CountBySystem()
{
    If '$SYSTEM.Mirror.IsPrimary() {
        Write "NOTPRIMARY"
        Quit
    }
    Set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT ServerName, COUNT(*) FROM ""Order"" GROUP BY ServerName")
    While rs.%Next() { Write !, rs.%GetData(1), "|", rs.%GetData(2) }
}

ClassMethod Reset()
{
    Kill ^MIRRORTEST
    Set rs = ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM ""Order""")
}

}
