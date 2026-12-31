package ma.emsi.taskflow;

import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Provoque volontairement des erreurs et des lenteurs pour tester les alertes.
 * Activé en développement et en recette, jamais en production.
 */
@RestController
@RequestMapping("/api/demo")
@ConditionalOnProperty(name = "app.demo-enabled", havingValue = "true")
public class DemoController {

    @GetMapping("/error")
    public void error() {
        throw new IllegalStateException("Erreur volontaire pour tester l'alerte");
    }

    @GetMapping("/slow")
    public String slow() throws InterruptedException {
        Thread.sleep(800);
        return "réponse lente volontaire";
    }
}
