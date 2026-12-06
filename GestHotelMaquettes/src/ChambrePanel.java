import java.awt.BorderLayout;
import java.sql.SQLException;
import java.util.List;
import javax.swing.JComboBox;
import javax.swing.JComponent;
import javax.swing.JOptionPane;
import javax.swing.JPanel;
import javax.swing.JTabbedPane;
import javax.swing.JTable;
import javax.swing.JTextField;
import javax.swing.table.DefaultTableModel;

public class ChambrePanel extends ModulePanel {

    private static final String[] COLONNES = {
        "N° chambre", "Type", "Capacité", "Position", "Prix / nuit",
        "Statut", "Équipements"
    };

    private final JTable table;
    private final JTable tableEquipements;
    private final boolean peutEcrire;

    public ChambrePanel(String login, String role, ResponseArea responseArea) {
        super("Gestion des chambres",
                "Consultation et gestion des chambres de l'hôtel",
                login, role, responseArea);

        peutEcrire = estChef();
        table = creerTable(modeleVide());
        tableEquipements = creerTable(modeleEquipementsVide());

        JPanel chambres = new JPanel(new BorderLayout(8, 8));
        chambres.setOpaque(false);
        chambres.add(creerBarre(), BorderLayout.NORTH);
        chambres.add(scrollTable(table), BorderLayout.CENTER);

        JPanel equipements = new JPanel(new BorderLayout(8, 8));
        equipements.setOpaque(false);
        equipements.add(creerBarreEquipements(), BorderLayout.NORTH);
        equipements.add(scrollTable(tableEquipements), BorderLayout.CENTER);

        JTabbedPane onglets = new JTabbedPane();
        onglets.addTab("Chambres", chambres);
        onglets.addTab("Liste des équipements", equipements);
        add(onglets, BorderLayout.CENTER);

        charger();
        chargerEquipements();
    }

    private DefaultTableModel modeleVide() {
        return new DefaultTableModel(COLONNES, 0) {
            @Override
            public boolean isCellEditable(int row, int column) {
                return false;
            }
        };
    }

    private DefaultTableModel modeleEquipementsVide() {
        return new DefaultTableModel(new String[]{"Id", "Libellé"}, 0) {
            @Override
            public boolean isCellEditable(int row, int column) {
                return false;
            }
        };
    }

    private JPanel creerBarre() {
        if (peutEcrire) {
            return creerBarreActions(
                    bouton("Ajouter", this::ajouter),
                    bouton("Modifier", this::modifier),
                    bouton("Supprimer", this::supprimer),
                    bouton("Maintenance", this::declarerMaintenance),
                    bouton("Fin maintenance", this::finMaintenance),
                    bouton("+ Équipement", this::ajouterEquipement),
                    bouton("- Équipement", this::retirerEquipement),
                    bouton("Rechercher", this::rechercher),
                    bouton("Actualiser", this::charger)
            );
        }
        return creerBarreActions(
                bouton("Rechercher", this::rechercher),
                bouton("Actualiser", this::charger)
        );
    }

    private JPanel creerBarreEquipements() {
        return creerBarreActions(
                bouton("Actualiser", this::chargerEquipements)
        );
    }

    private void charger() {
        try {
            DefaultTableModel modele = DbCall.rechercher(
                    "PKG_CHAMBRE.rechercher(?)", COLONNES,
                    DbCall.P.texte(login));
            remplacerModele(table, modele);
            info("Chambres chargées : " + modele.getRowCount());
        } catch (SQLException ex) {
            erreur(ex);
        }
    }

    private void chargerEquipements() {
        DefaultTableModel modele = modeleEquipementsVide();
        try {
            List<EquipementDao.Equipement> equipements = EquipementDao.listerTous();
            for (EquipementDao.Equipement equipement : equipements) {
                modele.addRow(new Object[]{
                    equipement.getId(),
                    equipement.getLibelle()
                });
            }
            remplacerModele(tableEquipements, modele);
            info("Équipements disponibles : " + modele.getRowCount());
        } catch (SQLException ex) {
            erreur(ex);
        }
    }

    private void rechercher() {
        JTextField num = champ("");
        JComboBox<String> type = combo("Tous", "SIMPLE", "DOUBLE", "TWIN",
                "FAMILIALE", "SUITE");
        JComboBox<String> position = combo("Toutes", "FACE_MER", "VUE_PARTIELLE",
                "SANS_VUE");
        JComboBox<String> statut = combo("Tous", "DISPONIBLE", "OCCUPEE",
                "MAINTENANCE");
        JTextField capaciteMin = champ("");
        JTextField equipement = champ("");
        JTextField debut = champ("");
        JTextField fin = champ("");

        JPanel form = formulaire(
                new String[]{"N° chambre", "Type", "Position", "Statut",
                    "Capacité minimale", "Équipement", "Disponible du (yyyy-MM-dd)",
                    "Au (yyyy-MM-dd)"},
                new JComponent[]{num, type, position, statut, capaciteMin,
                    equipement, debut, fin});

        int choix = JOptionPane.showConfirmDialog(this, form, "Rechercher des chambres",
                JOptionPane.OK_CANCEL_OPTION, JOptionPane.PLAIN_MESSAGE);
        if (choix != JOptionPane.OK_OPTION) {
            return;
        }

        try {
            DefaultTableModel modele = DbCall.rechercher(
                    "PKG_CHAMBRE.rechercher(?, ?, ?, ?, ?, ?, ?, ?, ?)", COLONNES,
                    DbCall.P.texte(login),
                    DbCall.P.texte(texteOuNull(num.getText())),
                    DbCall.P.texte(valeurCombo(type)),
                    DbCall.P.texte(valeurCombo(position)),
                    DbCall.P.texte(valeurCombo(statut)),
                    DbCall.P.nombre(lireEntier(capaciteMin.getText())),
                    DbCall.P.texte(texteOuNull(equipement.getText())),
                    DbCall.P.date(lireDate(debut.getText())),
                    DbCall.P.date(lireDate(fin.getText())));
            remplacerModele(table, modele);
            info("Résultat de recherche : " + modele.getRowCount() + " chambre(s)");
        } catch (Exception ex) {
            erreur(ex);
        }
    }

    private String valeurCombo(JComboBox<String> combo) {
        return combo.getSelectedIndex() == 0 ? null : (String) combo.getSelectedItem();
    }

    private void ajouter() {
        JTextField num = champ("");
        JComboBox<String> type = combo("SIMPLE", "DOUBLE", "TWIN", "FAMILIALE",
                "SUITE");
        JTextField capacite = champ("");
        JComboBox<String> position = combo("FACE_MER", "VUE_PARTIELLE", "SANS_VUE");
        JTextField prix = champ("");

        JPanel form = formulaire(
                new String[]{"N° chambre", "Type", "Capacité", "Position",
                    "Prix / nuit"},
                new JComponent[]{num, type, capacite, position, prix});

        int choix = JOptionPane.showConfirmDialog(this, form, "Ajouter une chambre",
                JOptionPane.OK_CANCEL_OPTION, JOptionPane.PLAIN_MESSAGE);
        if (choix != JOptionPane.OK_OPTION) {
            return;
        }

        try {
            DbCall.executer("PKG_CHAMBRE.ajouter(?, ?, ?, ?, ?, ?)",
                    DbCall.P.texte(login),
                    DbCall.P.texte(texteOuNull(num.getText())),
                    DbCall.P.texte((String) type.getSelectedItem()),
                    DbCall.P.nombre(lireEntier(capacite.getText())),
                    DbCall.P.texte((String) position.getSelectedItem()),
                    DbCall.P.decimal(lireDecimal(prix.getText())));
            ok("Chambre " + num.getText().trim() + " ajoutée");
            charger();
        } catch (Exception ex) {
            erreur(ex);
        }
    }

    private void modifier() {
        int ligne = ligneSelectionnee(table);
        if (ligne < 0) {
            return;
        }

        String num = texteCellule(table, ligne, 0);
        JComboBox<String> type = combo("SIMPLE", "DOUBLE", "TWIN", "FAMILIALE",
                "SUITE");
        type.setSelectedItem(texteCellule(table, ligne, 1));
        JTextField capacite = champ(String.valueOf(entierCellule(table, ligne, 2)));
        JComboBox<String> position = combo("FACE_MER", "VUE_PARTIELLE", "SANS_VUE");
        position.setSelectedItem(texteCellule(table, ligne, 3));
        JTextField prix = champ(String.valueOf(table.getModel().getValueAt(ligne, 4)));

        JPanel form = formulaire(
                new String[]{"N° chambre", "Type", "Capacité", "Position",
                    "Prix / nuit"},
                new JComponent[]{champ(num), type, capacite, position, prix});
        ((JTextField) form.getComponent(1)).setEditable(false);

        int choix = JOptionPane.showConfirmDialog(this, form, "Modifier la chambre",
                JOptionPane.OK_CANCEL_OPTION, JOptionPane.PLAIN_MESSAGE);
        if (choix != JOptionPane.OK_OPTION) {
            return;
        }

        try {
            DbCall.executer("PKG_CHAMBRE.modifier(?, ?, ?, ?, ?, ?)",
                    DbCall.P.texte(login),
                    DbCall.P.texte(num),
                    DbCall.P.texte((String) type.getSelectedItem()),
                    DbCall.P.nombre(lireEntier(capacite.getText())),
                    DbCall.P.texte((String) position.getSelectedItem()),
                    DbCall.P.decimal(lireDecimal(prix.getText())));
            ok("Chambre " + num + " modifiée");
            charger();
        } catch (Exception ex) {
            erreur(ex);
        }
    }

    private void supprimer() {
        int ligne = ligneSelectionnee(table);
        if (ligne < 0) {
            return;
        }

        String num = texteCellule(table, ligne, 0);
        if (!confirmer("Supprimer la chambre " + num + " ?")) {
            return;
        }

        try {
            DbCall.executer("PKG_CHAMBRE.supprimer(?, ?)",
                    DbCall.P.texte(login), DbCall.P.texte(num));
            ok("Chambre " + num + " supprimée");
            charger();
        } catch (SQLException ex) {
            erreur(ex);
        }
    }

    private void declarerMaintenance() {
        chambreSelectionnee("Déclarer en maintenance", "PKG_CHAMBRE.declarer_maintenance");
    }

    private void finMaintenance() {
        chambreSelectionnee("Terminer la maintenance", "PKG_CHAMBRE.fin_maintenance");
    }

    private void chambreSelectionnee(String message, String appel) {
        int ligne = ligneSelectionnee(table);
        if (ligne < 0) {
            return;
        }

        String num = texteCellule(table, ligne, 0);
        if (!confirmer(message + " : chambre " + num + " ?")) {
            return;
        }

        try {
            DbCall.executer(appel + "(?, ?)",
                    DbCall.P.texte(login), DbCall.P.texte(num));
            ok(message + " : chambre " + num);
            charger();
        } catch (SQLException ex) {
            erreur(ex);
        }
    }

    private void ajouterEquipement() {
        equiper("Ajouter un équipement", "PKG_CHAMBRE.ajouter_equipement", true);
    }

    private void retirerEquipement() {
        equiper("Retirer un équipement", "PKG_CHAMBRE.retirer_equipement", false);
    }

    private void equiper(String message, String appel, boolean ajout) {
        int ligne = ligneSelectionnee(table);
        if (ligne < 0) {
            return;
        }

        String num = texteCellule(table, ligne, 0);
        List<EquipementDao.Equipement> equipements;
        try {
            equipements = ajout
                    ? EquipementDao.listerNonAssocies(num)
                    : EquipementDao.listerAssocies(num);
        } catch (SQLException ex) {
            erreur(ex);
            return;
        }

        if (equipements.isEmpty()) {
            info(ajout
                    ? "Tous les équipements sont déjà associés à la chambre " + num + "."
                    : "Aucun équipement n'est associé à la chambre " + num + ".");
            return;
        }

        JComboBox<EquipementDao.Equipement> choixEquipement =
                new JComboBox<>(equipements.toArray(
                        new EquipementDao.Equipement[0]));
        JPanel form = formulaire(
                new String[]{"Chambre", "Équipement"},
                new JComponent[]{champ(num), choixEquipement});
        ((JTextField) form.getComponent(1)).setEditable(false);

        int choix = JOptionPane.showConfirmDialog(this, form, message,
                JOptionPane.OK_CANCEL_OPTION, JOptionPane.PLAIN_MESSAGE);
        if (choix != JOptionPane.OK_OPTION) {
            return;
        }

        EquipementDao.Equipement equipement =
                (EquipementDao.Equipement) choixEquipement.getSelectedItem();
        try {
            DbCall.executer(appel + "(?, ?, ?)",
                    DbCall.P.texte(login),
                    DbCall.P.texte(num),
                    DbCall.P.nombre(equipement.getId()));
            ok(message + " : " + equipement.getLibelle()
                    + " (chambre " + num + ")");
            charger();
            chargerEquipements();
        } catch (SQLException ex) {
            erreur(ex);
        }
    }
}
