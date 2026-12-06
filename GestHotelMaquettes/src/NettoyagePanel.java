import java.awt.BorderLayout;
import java.sql.SQLException;
import javax.swing.JComboBox;
import javax.swing.JComponent;
import javax.swing.JOptionPane;
import javax.swing.JPanel;
import javax.swing.JTable;
import javax.swing.JTextField;
import javax.swing.table.DefaultTableModel;

public class NettoyagePanel extends ModulePanel {

    private static final String[] COLONNES = {
        "N° chambre", "Date", "Id employé", "Employé", "Demi-journée",
        "Nombre", "Observation", "État"
    };

    private final JTable table;

    public NettoyagePanel(String login, String role, ResponseArea responseArea) {
        super("Gestion des nettoyages",
                "Planification, suivi et mise à jour de l'état des nettoyages",
                login, role, responseArea);

        table = creerTable(modeleVide());

        JPanel contenu = new JPanel(new BorderLayout(8, 8));
        contenu.setOpaque(false);
        contenu.add(creerBarre(), BorderLayout.NORTH);
        contenu.add(scrollTable(table), BorderLayout.CENTER);
        add(contenu, BorderLayout.CENTER);

        charger();
    }

    private DefaultTableModel modeleVide() {
        return new DefaultTableModel(COLONNES, 0) {
            @Override
            public boolean isCellEditable(int row, int column) {
                return false;
            }
        };
    }

    private JPanel creerBarre() {
        JPanel barre = new JPanel(new java.awt.FlowLayout(java.awt.FlowLayout.LEFT, 6, 4));
        barre.setOpaque(false);

        if (estChef()) {
            barre.add(bouton("Planifier la journée", this::planifier));
            barre.add(bouton("Affecter", this::affecter));
        }
        if (estChef() || estFemmeDeChambre()) {
            barre.add(bouton("Démarrer", this::demarrer));
            barre.add(bouton("Terminer", this::terminer));
        }
        if (estChef()) {
            barre.add(bouton("Modifier", this::modifier));
            barre.add(bouton("Annuler", this::annuler));
        }
        if (estChef() || estReceptionniste()) {
            barre.add(bouton("Chambres sans nettoyage", this::chambresSansNettoyage));
        }
        barre.add(bouton("Statistiques", this::statistiques));
        barre.add(bouton("Rechercher", this::rechercher));
        barre.add(bouton("Actualiser", this::charger));
        return barre;
    }

    private void charger() {
        try {
            DefaultTableModel modele = DbCall.rechercher(
                    "PKG_NETTOYAGE.rechercher(?)", COLONNES,
                    DbCall.P.texte(login));
            remplacerModele(table, modele);
            info("Nettoyages chargés : " + modele.getRowCount());
        } catch (SQLException ex) {
            erreur(ex);
        }
    }

    private void rechercher() {
        JTextField chambre = champ("");
        JTextField debut = champ("");
        JTextField fin = champ("");
        JTextField employe = champ("");
        JComboBox<String> etat = combo("Tous", "PROGRAMMER", "ENCOURS", "TERMINER",
                "ANNULE");
        JComboBox<String> observation = combo("Non", "Oui");

        JPanel form = formulaire(
                new String[]{"Chambre", "Du (yyyy-MM-dd)", "Au (yyyy-MM-dd)",
                    "Id employé", "État", "Avec observation"},
                new JComponent[]{chambre, debut, fin, employe, etat, observation});

        int choix = JOptionPane.showConfirmDialog(this, form, "Rechercher des nettoyages",
                JOptionPane.OK_CANCEL_OPTION, JOptionPane.PLAIN_MESSAGE);
        if (choix != JOptionPane.OK_OPTION) {
            return;
        }

        try {
            String etatChoisi = etat.getSelectedIndex() == 0
                    ? null : (String) etat.getSelectedItem();
            String avecObservation = observation.getSelectedIndex() == 1 ? "O" : "N";
            DefaultTableModel modele = DbCall.rechercher(
                    "PKG_NETTOYAGE.rechercher(?, ?, ?, ?, ?, ?, ?)", COLONNES,
                    DbCall.P.texte(login),
                    DbCall.P.texte(texteOuNull(chambre.getText())),
                    DbCall.P.date(lireDate(debut.getText())),
                    DbCall.P.date(lireDate(fin.getText())),
                    DbCall.P.nombre(estFemmeDeChambre()
                            ? null : lireEntier(employe.getText())),
                    DbCall.P.texte(etatChoisi),
                    DbCall.P.texte(avecObservation));
            remplacerModele(table, modele);
            info("Résultat de recherche : " + modele.getRowCount() + " nettoyage(s)");
        } catch (Exception ex) {
            erreur(ex);
        }
    }

    private void planifier() {
        String saisie = JOptionPane.showInputDialog(this,
                "Date à planifier (yyyy-MM-dd, vide = aujourd'hui) :");
        if (saisie == null) {
            return;
        }

        try {
            int nombre = DbCall.procedureSortieNombre(
                    "PKG_NETTOYAGE.planifier_jour(?, ?, ?)", 3,
                    DbCall.P.texte(login),
                    DbCall.P.date(lireDate(saisie)));
            ok("Planification terminée : " + nombre + " chambre(s) affectée(s)");
            charger();
        } catch (Exception ex) {
            erreur(ex);
        }
    }

    private void affecter() {
        JTextField chambre = champ("");
        JTextField date = champ("");
        JTextField employe = champ("");
        JComboBox<String> demiJournee = combo("MATIN", "APRES_MIDI");
        JTextField observation = champ("");

        JPanel form = formulaire(
                new String[]{"Chambre", "Date (yyyy-MM-dd)", "Id employé",
                    "Demi-journée", "Observation"},
                new JComponent[]{chambre, date, employe, demiJournee, observation});

        int choix = JOptionPane.showConfirmDialog(this, form, "Affecter un nettoyage",
                JOptionPane.OK_CANCEL_OPTION, JOptionPane.PLAIN_MESSAGE);
        if (choix != JOptionPane.OK_OPTION) {
            return;
        }

        try {
            DbCall.executer("PKG_NETTOYAGE.affecter(?, ?, ?, ?, ?, ?)",
                    DbCall.P.texte(login),
                    DbCall.P.texte(texteOuNull(chambre.getText())),
                    DbCall.P.date(lireDate(date.getText())),
                    DbCall.P.nombre(lireEntier(employe.getText())),
                    DbCall.P.texte((String) demiJournee.getSelectedItem()),
                    DbCall.P.texte(texteOuNull(observation.getText())));
            ok("Nettoyage affecté à la chambre " + chambre.getText().trim());
            charger();
        } catch (Exception ex) {
            erreur(ex);
        }
    }

    private void demarrer() {
        int ligne = ligneSelectionnee(table);
        if (ligne < 0) {
            return;
        }

        String chambre = texteCellule(table, ligne, 0);
        java.sql.Date date = dateCellule(table, ligne, 1);
        try {
            DbCall.executer("PKG_NETTOYAGE.demarrer(?, ?, ?)",
                    DbCall.P.texte(login),
                    DbCall.P.texte(chambre),
                    DbCall.P.date(date));
            ok("Nettoyage démarré : chambre " + chambre);
            charger();
        } catch (SQLException ex) {
            erreur(ex);
        }
    }

    private void terminer() {
        int ligne = ligneSelectionnee(table);
        if (ligne < 0) {
            return;
        }

        String chambre = texteCellule(table, ligne, 0);
        java.sql.Date date = dateCellule(table, ligne, 1);
        try {
            DbCall.executer("PKG_NETTOYAGE.modifier(?, ?, ?, ?, ?, ?)",
                    DbCall.P.texte(login),
                    DbCall.P.texte(chambre),
                    DbCall.P.date(date),
                    DbCall.P.nulNombre(),
                    DbCall.P.texte("TERMINER"),
                    DbCall.P.nulTexte());
            ok("Nettoyage terminé : chambre " + chambre);
            charger();
        } catch (SQLException ex) {
            erreur(ex);
        }
    }

    private void modifier() {
        int ligne = ligneSelectionnee(table);
        if (ligne < 0) {
            return;
        }

        String chambre = texteCellule(table, ligne, 0);
        java.sql.Date date = dateCellule(table, ligne, 1);
        JTextField nombre = champ(String.valueOf(entierCellule(table, ligne, 5)));
        JComboBox<String> etat = combo("Inchangé", "TERMINER");
        JTextField observation = champ(texteCellule(table, ligne, 6));

        JPanel form = formulaire(
                new String[]{"Chambre", "Date", "Nombre de nettoyages",
                    "Nouvel état", "Observation"},
                new JComponent[]{champ(chambre), champ(String.valueOf(date)),
                    nombre, etat, observation});
        ((JTextField) form.getComponent(1)).setEditable(false);
        ((JTextField) form.getComponent(3)).setEditable(false);

        int choix = JOptionPane.showConfirmDialog(this, form, "Modifier le nettoyage",
                JOptionPane.OK_CANCEL_OPTION, JOptionPane.PLAIN_MESSAGE);
        if (choix != JOptionPane.OK_OPTION) {
            return;
        }

        try {
            String nouvelEtat = etat.getSelectedIndex() == 0
                    ? null : (String) etat.getSelectedItem();
            DbCall.executer("PKG_NETTOYAGE.modifier(?, ?, ?, ?, ?, ?)",
                    DbCall.P.texte(login),
                    DbCall.P.texte(chambre),
                    DbCall.P.date(date),
                    DbCall.P.nombre(lireEntier(nombre.getText())),
                    DbCall.P.texte(nouvelEtat),
                    DbCall.P.texte(texteOuNull(observation.getText())));
            ok("Nettoyage modifié : chambre " + chambre);
            charger();
        } catch (Exception ex) {
            erreur(ex);
        }
    }

    private void annuler() {
        int ligne = ligneSelectionnee(table);
        if (ligne < 0) {
            return;
        }

        String chambre = texteCellule(table, ligne, 0);
        java.sql.Date date = dateCellule(table, ligne, 1);
        if (!confirmer("Annuler le nettoyage de la chambre " + chambre + " ?")) {
            return;
        }

        try {
            DbCall.executer("PKG_NETTOYAGE.annuler(?, ?, ?)",
                    DbCall.P.texte(login),
                    DbCall.P.texte(chambre),
                    DbCall.P.date(date));
            ok("Nettoyage annulé : chambre " + chambre);
            charger();
        } catch (SQLException ex) {
            erreur(ex);
        }
    }

    private void chambresSansNettoyage() {
        String saisie = JOptionPane.showInputDialog(this,
                "Date à contrôler (yyyy-MM-dd, vide = aujourd'hui) :");
        if (saisie == null) {
            return;
        }

        try {
            DefaultTableModel modele = DbCall.rechercher(
                    "PKG_NETTOYAGE.chambres_sans_nettoyage(?, ?)",
                    new String[]{"N° chambre", "Type", "Statut"},
                    DbCall.P.texte(login),
                    DbCall.P.date(lireDate(saisie)));
            if (modele.getRowCount() == 0) {
                info("Toutes les chambres ont un nettoyage pour cette date.");
            }
            afficherTable("Chambres sans nettoyage", modele);
        } catch (Exception ex) {
            erreur(ex);
        }
    }

    private void statistiques() {
        JTextField chambre = champ("");
        JTextField debut = champ("");
        JTextField fin = champ("");
        JTextField employe = champ("");

        JPanel form = formulaire(
                new String[]{"Chambre", "Du (yyyy-MM-dd)", "Au (yyyy-MM-dd)",
                    "Id employé"},
                new JComponent[]{chambre, debut, fin, employe});

        int choix = JOptionPane.showConfirmDialog(this, form,
                "Statistiques des nettoyages terminés",
                JOptionPane.OK_CANCEL_OPTION, JOptionPane.PLAIN_MESSAGE);
        if (choix != JOptionPane.OK_OPTION) {
            return;
        }

        try {
            int total = DbCall.fonctionNombre(
                    "PKG_NETTOYAGE.nb_nettoyages_effectues(?, ?, ?, ?, ?)",
                    DbCall.P.texte(login),
                    DbCall.P.texte(texteOuNull(chambre.getText())),
                    DbCall.P.date(lireDate(debut.getText())),
                    DbCall.P.date(lireDate(fin.getText())),
                    DbCall.P.nombre(estFemmeDeChambre()
                            ? null : lireEntier(employe.getText())));
            ok("Nettoyages terminés : " + total);
            JOptionPane.showMessageDialog(this,
                    "Nombre total de nettoyages terminés : " + total,
                    "Statistiques", JOptionPane.INFORMATION_MESSAGE);
        } catch (Exception ex) {
            erreur(ex);
        }
    }
}
