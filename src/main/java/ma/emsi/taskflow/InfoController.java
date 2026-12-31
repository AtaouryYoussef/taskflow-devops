package ma.emsi.taskflow;

import java.util.Map;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/** Indique l'environnement, la version déployée et le pod qui répond. */
@RestController
public class InfoController {

    private final Map<String, String> info;

    public InfoController(@Value("${app.environment}") String environment,
                          @Value("${app.version}") String version,
                          @Value("${HOSTNAME:local}") String pod) {
        this.info = Map.of("environment", environment, "version", version, "pod", pod);
    }

    @GetMapping("/api/info")
    public Map<String, String> info() {
        return info;
    }
}
