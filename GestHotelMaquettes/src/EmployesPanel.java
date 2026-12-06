import java.awt.BorderLayout;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import javax.swing.JComboBox;
import javax.swing.JComponent;
import javax.swing.JOptionPane;
import javax.swing.JPanel;
import javax.swing.JTable;
import javax.swing.JTextField;
import javax.swing.table.DefaultTableModel;

public class EmployesPanel extends ModulePanel {

    private static final String[] COLONNES = {
        "Id", "Nom", "Prénom", "Poste", "Téléphone", "Email", "Salaire",
        "Login", "Rôle", "Statut", "Embauche"
    };

    private static final String SQL =
            "SELECT e.IdEmploye, e.NomEmp, e.PrenomEmp, e.POSTE, e.TelEmp, "
            + "e.EmailEmp, e.SALAIRE, u.Login, u.ROLE, e.STATUT, e.DATE_EMBAUCHE "
            + "FROM EMPLOYE e LEFT JOIN UTILISATEUR u ON u.IdEmploye = e.IdEmploye "
            + "WHERE (? IS NULL OR UPPER(e.NomEmp || ' ' || e.PrenomEmp) LIKE '%' || UPPER(?) || '%') "
            + "AND (? IS NULL OR UPPER(e.POSTE) LIKE '%' || UPPER(?) || '%') "
            + "AND (? IS NULL OR u.ROLE = ?) "
            + "AND (? IS NULL OR e.STATUT = ?) "
            + "ORDER BY e.IdEmploye";

    private final JTable table;

    public EmployesPanel(String login, String role, ResponseArea responseArea) {
        super("Gestion des employés",
                "Consultation des employés et de leurs comptes utilisateurs",
                login, role, responseArea);

        table = creerTable(modeleVide());

        JPanel contenu = new JPanel(new BorderLayout(8, 8));
        contenu.setOpaque(false);
        contenu.add(creerBarreActions(
                bouton("Rechercher", this::rechercher),
                bouton("Activer / Désactiver", this::basculerStatut),
                bouton("Actualiser", () -> charger(null, null, null, null))
        ), BorderLayout.NORTH);
        contenu.add(scrollTable(table), BorderLayout.CENTER);
        add(contenu, BorderLayout.CENTER);

        charger(null, null, null, null);
    }

    private DefaultTableModel modeleVide() {
        return new DefaultTableModel(COLONNES, 0) {
            @Override
            public boolean isCellEditable(int row, int column) {
                return false;
            }
        };
    }

    private void charger(String nom, String poste, String role, String statut) {
        DefaultTableModel modele = modeleVide();
        try (Connection conn = Db.getConnection();
             PreparedStatement ps = conn.prepareStatement(SQL)) {
            for (int i = 0; i < 4; i++) {
                String valeur = i == 0 ? nom : i == 1 ? poste : i == 2 ? role : statut;
                ps.setString(i * 2 + 1, valeur);
                ps.setString(i * 2 + 2, valeur);
            }

            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    modele.addRow(new Object[]{
                        rs.getObject("IdEmploye"),
                        rs.getObject("NomEmp"),
                        rs.getObject("PrenomEmp"),
                        rs.getObject("POSTE"),
                        rs.getObject("TelEmp"),
                        rs.getObject("EmailEmp"),
                        rs.getObject("SALAIRE"),
                        rs.getObject("Login"),
                        rs.getObject("ROLE"),
                        rs.getObject("STATUT"),
                        rs.getObject("DATE_EMBAUCHE")
                    });
                }
            }

            remplacerModele(table, modele);
            info("Employés chargés : " + modele.getRowCount());
        } catch (SQLException ex) {
            erreur(ex);
        }
    }

    private void rechercher() {
        JTextField nom = champ("");
        JTextField poste = champ("");
        JComboBox<String> role = combo("Tous", "ADMINISTRATEUR",
                "CHEF RECEPTIONNISTE", "RECEPTIONNISTE", "FEMME DE CHAMBRE");
        JComboBox<String> statut = combo("Tous", "ACTIF", "INACTIF");

        JPanel form = formulaire(
                new String[]{"Nom ou prénom", "Poste", "Rôle", "Statut"},
                new JComponent[]{nom, poste, role, statut});

        int choix = JOptionPane.showConfirmDialog(this, form, "Rechercher des employés",
                JOptionPane.OK_CANCEL_OPTION, JOptionPane.PLAIN_MESSAGE);
        if (choix != JOptionPane.OK_OPTION) {
            return;
        }

        charger(
                texteOuNull(nom.getText()),
                texteOuNull(poste.getText()),
                role.getSelectedIndex() == 0 ? null : (String) role.getSelectedItem(),
                statut.getSelectedIndex() == 0 ? null : (String) statut.getSelectedItem()
        );
    }

    private void basculerStatut() {
        int ligne = ligneSelectionnee(table);
        if (ligne < 0) {
            return;
        }

        Integer id = entierCellule(table, ligne, 0);
        String nom = texteCellule(table, ligne, 1);
        String prenom = texteCellule(table, ligne, 2);
        String statut = texteCellule(table, ligne, 9);
        String nouveau = "ACTIF".equals(statut) ? "INACTIF" : "ACTIF";

        if (!confirmer("Passer " + prenom + " " + nom + " au statut " + nouveau + " ?")) {
            return;
        }

        try (Connection conn = Db.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                     "UPDATE EMPLOYE SET STATUT = ? WHERE IdEmploye = ?")) {
            ps.setString(1, nouveau);
            ps.setInt(2, id);
            int nb = ps.executeUpdate();
            if (nb == 1) {
                ok("Employé " + id + " : statut " + nouveau);
                charger(null, null, null, null);
            } else {
                erreur("Aucun employé trouvé avec l'id " + id);
            }
        } catch (SQLException ex) {
            erreur(ex);
        }
    }
}
