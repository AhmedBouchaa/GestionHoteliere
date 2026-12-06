import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;

public final class EquipementDao {

    public static final class Equipement {
        private final int id;
        private final String libelle;

        public Equipement(int id, String libelle) {
            this.id = id;
            this.libelle = libelle;
        }

        public int getId() {
            return id;
        }

        public String getLibelle() {
            return libelle;
        }

        @Override
        public String toString() {
            return libelle;
        }
    }

    private EquipementDao() {
    }

    public static List<Equipement> listerTous() throws SQLException {
        return lire(
                "SELECT IdEquip, LibelleEquip FROM EQUIPEMENT ORDER BY LibelleEquip",
                null);
    }

    public static List<Equipement> listerAssocies(String numChambre) throws SQLException {
        return lire(
                "SELECT e.IdEquip, e.LibelleEquip "
                + "FROM EQUIPEMENT e "
                + "JOIN CHAMBRE_EQUIPEMENT ce ON ce.IdEquip = e.IdEquip "
                + "WHERE ce.NumChambre = ? "
                + "ORDER BY e.LibelleEquip",
                numChambre);
    }

    public static List<Equipement> listerNonAssocies(String numChambre) throws SQLException {
        return lire(
                "SELECT e.IdEquip, e.LibelleEquip "
                + "FROM EQUIPEMENT e "
                + "WHERE NOT EXISTS ("
                + "  SELECT 1 FROM CHAMBRE_EQUIPEMENT ce "
                + "  WHERE ce.IdEquip = e.IdEquip AND ce.NumChambre = ?"
                + ") "
                + "ORDER BY e.LibelleEquip",
                numChambre);
    }

    private static List<Equipement> lire(String sql, String numChambre)
            throws SQLException {
        List<Equipement> equipements = new ArrayList<>();
        try (Connection conn = Db.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            if (numChambre != null) {
                ps.setString(1, numChambre);
            }
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    equipements.add(new Equipement(
                            rs.getInt("IdEquip"),
                            rs.getString("LibelleEquip")));
                }
            }
        }
        return equipements;
    }
}
