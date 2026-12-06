import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Types;

public class DbTest {

    public static void main(String[] args) {
        try (Connection conn = Db.getConnection()) {
            System.out.println("CONNEXION OK");
            System.out.println("DB: " + conn.getMetaData().getDatabaseProductVersion());

            try (CallableStatement cs = conn.prepareCall(
                    "BEGIN ? := PKG_NETTOYAGE.nb_nettoyages_effectues(?); END;")) {
                cs.registerOutParameter(1, Types.NUMERIC);
                cs.setString(2, "sgharbi");
                cs.execute();
                System.out.println("PKG_NETTOYAGE.nb_nettoyages_effectues OK: nb=" + cs.getInt(1));
            }

            try (CallableStatement cs = conn.prepareCall(
                    "BEGIN ? := PKG_CHAMBRE.est_disponible(?, ?, ?, ?); END;")) {
                cs.registerOutParameter(1, Types.NUMERIC);
                cs.setString(2, "sgharbi");
                cs.setString(3, "101");
                cs.setDate(4, java.sql.Date.valueOf("2026-12-01"));
                cs.setDate(5, java.sql.Date.valueOf("2026-12-02"));
                cs.execute();
                System.out.println("PKG_CHAMBRE.est_disponible OK: dispo=" + cs.getInt(1));
            }

            testerCurseur(conn, "PKG_CHAMBRE.rechercher", "PKG_CHAMBRE.rechercher");
            testerCurseur(conn, "PKG_CLIENT.rechercher", "PKG_CLIENT.rechercher");
            testerCurseur(conn, "PKG_RESERVATION.rechercher", "PKG_RESERVATION.rechercher");
            testerCurseur(conn, "PKG_NETTOYAGE.rechercher", "PKG_NETTOYAGE.rechercher");
        } catch (Exception e) {
            e.printStackTrace();
            System.exit(1);
        }
    }

    private static void testerCurseur(Connection conn, String nom, String appel) throws SQLException {
        try (CallableStatement cs = conn.prepareCall("BEGIN ? := " + appel + "(?); END;")) {
            cs.registerOutParameter(1, -10);
            cs.setString(2, "sgharbi");
            cs.execute();
            try (ResultSet rs = (ResultSet) cs.getObject(1)) {
                int lignes = 0;
                while (rs.next()) {
                    lignes++;
                }
                System.out.println(nom + " OK: " + lignes + " ligne(s)");
            }
        }
    }
}
