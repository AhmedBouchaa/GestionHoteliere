import java.awt.BorderLayout;
import java.sql.SQLException;
import javax.swing.JComboBox;
import javax.swing.JComponent;
import javax.swing.JOptionPane;
import javax.swing.JPanel;
import javax.swing.JTable;
import javax.swing.JTextField;
import javax.swing.table.DefaultTableModel;

public class ReservationPanel extends ModulePanel {

    private static final String[] COLONNES = {
        "N° réservation", "Id client", "Client", "Chambre", "Personnes",
        "Arrivée", "Départ", "Statut", "Actif", "Total", "Acompte"
    };

    private final JTable table;
    private final boolean peutEcrire;

    public ReservationPanel(String login, String role, ResponseArea responseArea) {
        super("Gestion des réservations",
                "Création, modification, annulation et recherche des réservations",
                login, role, responseArea);

        peutEcrire = estChef();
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
        if (peutEcrire) {
            return creerBarreActions(
                    bouton("Nouvelle réservation", this::ajouter),
                    bouton("Modifier", this::modifier),
                    bouton("Annuler", this::annuler),
                    bouton("Supprimer", this::supprimer),
                    bouton("Rechercher", this::rechercher),
                    bouton("Actualiser", this::charger)
            );
        }
        return creerBarreActions(
                bouton("Rechercher", this::rechercher),
                bouton("Actualiser", this::charger)
        );
    }

    private void charger() {
        try {
            DefaultTableModel modele = DbCall.rechercher(
                    "PKG_RESERVATION.rechercher(?)", COLONNES,
                    DbCall.P.texte(login));
            remplacerModele(table, modele);
            info("Réservations chargées : " + modele.getRowCount());
        } catch (SQLException ex) {
            erreur(ex);
        }
    }

    private void rechercher() {
        JTextField num = champ("");
        JTextField idClient = champ("");
        JTextField chambre = champ("");
        JTextField debut = champ("");
        JTextField fin = champ("");
        JComboBox<String> statut = combo("Toutes", "CONFIRMEE", "ANNULEE", "TERMINEE");
        JComboBox<String> mode = combo("ET", "OU");

        JPanel form = formulaire(
                new String[]{"N° réservation", "Id client", "Chambre",
                    "Arrivée à partir du (yyyy-MM-dd)", "Départ avant le (yyyy-MM-dd)",
                    "Statut", "Mode de recherche"},
                new JComponent[]{num, idClient, chambre, debut, fin, statut, mode});

        int choix = JOptionPane.showConfirmDialog(this, form, "Rechercher des réservations",
                JOptionPane.OK_CANCEL_OPTION, JOptionPane.PLAIN_MESSAGE);
        if (choix != JOptionPane.OK_OPTION) {
            return;
        }

        try {
            String statutChoisi = statut.getSelectedIndex() == 0
                    ? null : (String) statut.getSelectedItem();
            DefaultTableModel modele = DbCall.rechercher(
                    "PKG_RESERVATION.rechercher(?, ?, ?, ?, ?, ?, ?, ?)", COLONNES,
                    DbCall.P.texte(login),
                    DbCall.P.nombre(lireEntier(num.getText())),
                    DbCall.P.nombre(lireEntier(idClient.getText())),
                    DbCall.P.texte(texteOuNull(chambre.getText())),
                    DbCall.P.date(lireDate(debut.getText())),
                    DbCall.P.date(lireDate(fin.getText())),
                    DbCall.P.texte(statutChoisi),
                    DbCall.P.texte((String) mode.getSelectedItem()));
            remplacerModele(table, modele);
            info("Résultat de recherche : " + modele.getRowCount() + " réservation(s)");
        } catch (Exception ex) {
            erreur(ex);
        }
    }

    private void ajouter() {
        JTextField idClient = champ("");
        JTextField chambre = champ("");
        JTextField personnes = champ("");
        JTextField arrivee = champ("");
        JTextField depart = champ("");
        JTextField acompte = champ("");

        JPanel form = formulaire(
                new String[]{"Id client", "Chambre", "Nombre de personnes",
                    "Arrivée (yyyy-MM-dd)", "Départ (yyyy-MM-dd)",
                    "Acompte"},
                new JComponent[]{idClient, chambre, personnes, arrivee, depart, acompte});

        int choix = JOptionPane.showConfirmDialog(this, form, "Nouvelle réservation",
                JOptionPane.OK_CANCEL_OPTION, JOptionPane.PLAIN_MESSAGE);
        if (choix != JOptionPane.OK_OPTION) {
            return;
        }

        try {
            int numero = DbCall.procedureSortieNombre(
                    "PKG_RESERVATION.ajouter(?, ?, ?, ?, ?, ?, ?, ?)", 8,
                    DbCall.P.texte(login),
                    DbCall.P.nombre(lireEntier(idClient.getText())),
                    DbCall.P.texte(texteOuNull(chambre.getText())),
                    DbCall.P.nombre(lireEntier(personnes.getText())),
                    DbCall.P.date(lireDate(arrivee.getText())),
                    DbCall.P.date(lireDate(depart.getText())),
                    DbCall.P.decimal(lireDecimal(acompte.getText())));
            ok("Réservation créée : n° " + numero);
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

        Integer numero = entierCellule(table, ligne, 0);
        JTextField arrivee = champ(String.valueOf(dateCellule(table, ligne, 5)));
        JTextField depart = champ(String.valueOf(dateCellule(table, ligne, 6)));
        JTextField personnes = champ(String.valueOf(entierCellule(table, ligne, 4)));

        JPanel form = formulaire(
                new String[]{"N° réservation", "Arrivée (yyyy-MM-dd)",
                    "Départ (yyyy-MM-dd)", "Nombre de personnes"},
                new JComponent[]{champ(String.valueOf(numero)), arrivee, depart, personnes});
        ((JTextField) form.getComponent(1)).setEditable(false);

        int choix = JOptionPane.showConfirmDialog(this, form, "Modifier la réservation",
                JOptionPane.OK_CANCEL_OPTION, JOptionPane.PLAIN_MESSAGE);
        if (choix != JOptionPane.OK_OPTION) {
            return;
        }

        try {
            DbCall.executer("PKG_RESERVATION.modifier(?, ?, ?, ?, ?)",
                    DbCall.P.texte(login),
                    DbCall.P.nombre(numero),
                    DbCall.P.date(lireDate(arrivee.getText())),
                    DbCall.P.date(lireDate(depart.getText())),
                    DbCall.P.nombre(lireEntier(personnes.getText())));
            ok("Réservation n° " + numero + " modifiée");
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

        Integer numero = entierCellule(table, ligne, 0);
        String client = texteCellule(table, ligne, 2);
        if (!confirmer("Annuler la réservation n° " + numero + " de " + client + " ?")) {
            return;
        }

        try {
            DbCall.executer("PKG_RESERVATION.annuler(?, ?)",
                    DbCall.P.texte(login), DbCall.P.nombre(numero));
            ok("Réservation n° " + numero + " annulée");
            charger();
        } catch (SQLException ex) {
            erreur(ex);
        }
    }

    private void supprimer() {
        int ligne = ligneSelectionnee(table);
        if (ligne < 0) {
            return;
        }

        Integer numero = entierCellule(table, ligne, 0);
        if (!confirmer("Supprimer logiquement la réservation n° " + numero + " ?")) {
            return;
        }

        try {
            DbCall.executer("PKG_RESERVATION.supprimer_logique(?, ?)",
                    DbCall.P.texte(login), DbCall.P.nombre(numero));
            ok("Réservation n° " + numero + " supprimée logiquement");
            charger();
        } catch (SQLException ex) {
            erreur(ex);
        }
    }
}
