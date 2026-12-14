/// Test de bascule de miroir : insertion horodatée dans ^MIRRORTEST avec $SYSTEM
Class IRISAPP.MirrorTest
{

/// Insère l'enregistrement numéro n (fourni par le client) de façon atomique et idempotente :
/// ^MIRRORTEST(n) et la ligne SQL de la table "Order" sont validés dans la même transaction.
/// Si n existe déjà (retry après une bascule dont la réponse s'est perdue), rien n'est réinséré.
/// Retourne "horodatage|$SYSTEM"
ClassMethod Insert(n As %Integer) As %String
{
    If $Data(^MIRRORTEST(n)) Quit ^MIRRORTEST(n)
    Set ts = $ZDateTime($NOW(), 3, 1, 3), sys = $System
    TSTART
    Try {
        Set ^MIRRORTEST(n) = ts_"|"_sys
        // vrai INSERT INTO dans la table "Order" (mot réservé SQL => identifiant délimité)
        Set rs = ##class(%SQL.Statement).%ExecDirect(, "INSERT INTO ""Order"" (N, TS, ServerName) VALUES (?, ?, ?)", n, ts, sys)
        If rs.%SQLCODE < 0 Throw ##class(%Exception.SQL).CreateFromSQLCODE(rs.%SQLCODE, rs.%Message)
        TCOMMIT
    } Catch e {
        TROLLBACK
        Throw e
    }
    Quit ^MIRRORTEST(n)
}

/// Crée la table "Order" (N = numéro, TS = horodatage, ServerName = $SYSTEM) si elle n'existe pas
ClassMethod CreateTable()
{
    Set rs = ##class(%SQL.Statement).%ExecDirect(, "CREATE TABLE ""Order"" (N INTEGER, TS VARCHAR(23), ServerName VARCHAR(100))")
    If (rs.%SQLCODE < 0) && (rs.%SQLCODE '= -201) Throw ##class(%Exception.SQL).CreateFromSQLCODE(rs.%SQLCODE, rs.%Message)
}

/// Pour exécution en ligne de commande : écrit "n|horodatage|$SYSTEM" (ou NOTPRIMARY)
ClassMethod Run(n As %Integer)
{
    If '$SYSTEM.Mirror.IsPrimary() {
        Write "NOTPRIMARY"
        Quit
    }
    Write n_"|"_..Insert(n)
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

/// Repart de zéro : vide la globale et recrée la table "Order"
ClassMethod Reset()
{
    If '$SYSTEM.Mirror.IsPrimary() {
        Write "NOTPRIMARY"
        Quit
    }
    Kill ^MIRRORTEST
    Do ##class(%SQL.Statement).%ExecDirect(, "DROP TABLE ""Order""")
    Do ..CreateTable()
    Write "RESET|OK"
}

/// Écrit "nbGlobale|nMax|nbLignesSQL|nbNDistincts" (preuve d'absence de trou : tout doit être égal au nombre d'inserts)
ClassMethod Check()
{
    If '$SYSTEM.Mirror.IsPrimary() {
        Write "NOTPRIMARY"
        Quit
    }
    Set (g, max) = 0, k = ""
    For {
        Set k = $Order(^MIRRORTEST(k))
        Quit:k=""
        Set g = g + 1, max = k
    }
    Set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*), COUNT(DISTINCT N) FROM ""Order""")
    Do rs.%Next()
    Write g_"|"_max_"|"_rs.%GetData(1)_"|"_rs.%GetData(2)
}

}
