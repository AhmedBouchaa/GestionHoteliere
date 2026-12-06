import java.awt.BorderLayout;
import java.awt.Color;
import java.awt.Cursor;
import java.awt.Dimension;
import java.awt.FlowLayout;
import java.awt.Font;
import java.awt.event.ActionListener;
import java.awt.event.MouseAdapter;
import java.awt.event.MouseEvent;
import javax.swing.BorderFactory;
import javax.swing.JButton;
import javax.swing.JFrame;
import javax.swing.JLabel;
import javax.swing.JPanel;
import javax.swing.SwingConstants;

public class MainFrame extends JFrame {

    private static final Color PRIMARY = new Color(0, 102, 204);
    private static final Color HOVER = new Color(30, 130, 230);
    private static final Color BG_LIGHT = new Color(240, 248, 255);
    private static final Color TEXT_WHITE = Color.WHITE;

    private final String login;
    private final String role;
    private final JPanel contentPanel;
    private final ResponseArea responseArea;

    public MainFrame(String login, String role) {
        this.login = login;
        this.role = role;

        setTitle("GestHotel - Hôtel Les Palmiers");
        setDefaultCloseOperation(JFrame.EXIT_ON_CLOSE);
        setSize(1200, 760);
        setLocationRelativeTo(null);
        setLayout(new BorderLayout());

        add(creerNavbar(), BorderLayout.NORTH);

        contentPanel = new JPanel(new BorderLayout());
        contentPanel.setBackground(BG_LIGHT);
        add(contentPanel, BorderLayout.CENTER);

        responseArea = new ResponseArea();
        responseArea.setPreferredSize(new Dimension(0, 170));
        add(responseArea, BorderLayout.SOUTH);

        responseArea.ok("Connecté : " + login + " (" + role + ")");

        if (estAdmin() || estChef()) {
            afficherModule("Réservations");
        } else {
            afficherModule("Nettoyage");
        }
    }

    private JPanel creerNavbar() {
        JPanel navbar = new JPanel(new BorderLayout());
        navbar.setBackground(PRIMARY);
        navbar.setPreferredSize(new Dimension(0, 60));
        navbar.setBorder(BorderFactory.createEmptyBorder(0, 15, 0, 15));

        JLabel logo = new JLabel("Hôtel Les Palmiers");
        logo.setFont(new Font("Arial", Font.BOLD, 20));
        logo.setForeground(TEXT_WHITE);
        navbar.add(logo, BorderLayout.WEST);

        JPanel boutons = new JPanel(new FlowLayout(FlowLayout.LEFT, 5, 10));
        boutons.setOpaque(false);

        if (peutVoirEmployes()) {
            boutons.add(creerBouton("Employés", e -> afficherModule("Employés")));
        }
        if (peutVoirNettoyage()) {
            boutons.add(creerBouton("Nettoyage", e -> afficherModule("Nettoyage")));
        }
        if (peutVoirChambres()) {
            boutons.add(creerBouton("Chambres", e -> afficherModule("Chambres")));
        }
        if (peutVoirClients()) {
            boutons.add(creerBouton("Clients", e -> afficherModule("Clients")));
        }
        if (peutVoirReservations()) {
            boutons.add(creerBouton("Réservations", e -> afficherModule("Réservations")));
        }

        navbar.add(boutons, BorderLayout.CENTER);

        JPanel utilisateur = new JPanel(new FlowLayout(FlowLayout.RIGHT, 10, 10));
        utilisateur.setOpaque(false);

        JLabel lblUtilisateur = new JLabel(login + " (" + role + ")");
        lblUtilisateur.setForeground(TEXT_WHITE);
        lblUtilisateur.setFont(new Font("Arial", Font.PLAIN, 12));
        utilisateur.add(lblUtilisateur);

        JButton btnDeco = new JButton("Déconnexion");
        btnDeco.setBackground(new Color(200, 50, 50));
        btnDeco.setForeground(TEXT_WHITE);
        btnDeco.setFocusPainted(false);
        btnDeco.setBorderPainted(false);
        btnDeco.addActionListener(e -> {
            dispose();
            new LoginFrame().setVisible(true);
        });
        utilisateur.add(btnDeco);

        navbar.add(utilisateur, BorderLayout.EAST);
        return navbar;
    }

    private JButton creerBouton(String texte, ActionListener action) {
        JButton btn = new JButton(texte);
        btn.setForeground(TEXT_WHITE);
        btn.setBackground(PRIMARY);
        btn.setFocusPainted(false);
        btn.setBorderPainted(false);
        btn.setFont(new Font("Arial", Font.BOLD, 13));
        btn.setCursor(new Cursor(Cursor.HAND_CURSOR));
        btn.setBorder(BorderFactory.createEmptyBorder(10, 15, 10, 15));
        btn.addMouseListener(new MouseAdapter() {
            @Override
            public void mouseEntered(MouseEvent e) {
                btn.setBackground(HOVER);
            }

            @Override
            public void mouseExited(MouseEvent e) {
                btn.setBackground(PRIMARY);
            }
        });
        btn.addActionListener(action);
        return btn;
    }

    private void afficherModule(String nom) {
        contentPanel.removeAll();

        JPanel module;
        switch (nom) {
            case "Employés":
                module = new EmployesPanel(login, role, responseArea);
                break;
            case "Nettoyage":
                module = new NettoyagePanel(login, role, responseArea);
                break;
            case "Chambres":
                module = new ChambrePanel(login, role, responseArea);
                break;
            case "Clients":
                module = new ClientPanel(login, role, responseArea);
                break;
            case "Réservations":
                module = new ReservationPanel(login, role, responseArea);
                break;
            default:
                module = new JPanel(new BorderLayout());
                module.setBackground(BG_LIGHT);
                JLabel titre = new JLabel(nom + " - module inconnu", SwingConstants.CENTER);
                titre.setFont(new Font("Arial", Font.BOLD, 20));
                titre.setForeground(new Color(0, 70, 150));
                module.add(titre, BorderLayout.CENTER);
                break;
        }

        contentPanel.add(module, BorderLayout.CENTER);
        contentPanel.revalidate();
        contentPanel.repaint();

        responseArea.info("Module sélectionné : " + nom);
    }

    private boolean estAdmin() {
        return "ADMINISTRATEUR".equals(role);
    }

    private boolean estChef() {
        return "CHEF RECEPTIONNISTE".equals(role);
    }

    private boolean estReceptionniste() {
        return "RECEPTIONNISTE".equals(role);
    }

    private boolean estFemmeDeChambre() {
        return "FEMME DE CHAMBRE".equals(role);
    }

    private boolean peutVoirEmployes() {
        return estAdmin() || estChef();
    }

    private boolean peutVoirNettoyage() {
        return estChef() || estReceptionniste() || estFemmeDeChambre();
    }

    private boolean peutVoirChambres() {
        return estChef() || estFemmeDeChambre();
    }

    private boolean peutVoirClients() {
        return estChef();
    }

    private boolean peutVoirReservations() {
        return estAdmin() || estChef();
    }
}
