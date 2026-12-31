package ma.emsi.taskflow;

import static org.hamcrest.Matchers.hasSize;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;

/** Tests d'intégration : l'API complète avec une vraie base H2 en mémoire. */
@SpringBootTest(properties = "app.demo-enabled=false")
@AutoConfigureMockMvc
class TaskApiTest {

    @Autowired
    private MockMvc mvc;

    @Autowired
    private TaskRepository repository;

    @BeforeEach
    void viderLaBase() {
        repository.deleteAll();
    }

    @Test
    void cycleDeVieCompletDUneTache() throws Exception {
        mvc.perform(post("/api/tasks").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"title\":\"Préparer la démo\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.status").value("A_FAIRE"));

        Long id = repository.findAll().get(0).getId();

        mvc.perform(patch("/api/tasks/" + id).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"status\":\"EN_COURS\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("EN_COURS"));

        mvc.perform(get("/api/tasks"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(1)))
                .andExpect(jsonPath("$[0].status").value("EN_COURS"));

        mvc.perform(delete("/api/tasks/" + id)).andExpect(status().isNoContent());
        mvc.perform(get("/api/tasks")).andExpect(jsonPath("$", hasSize(0)));
    }

    @Test
    void unTitreVideEstRefuse() throws Exception {
        mvc.perform(post("/api/tasks").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"title\":\" \"}"))
                .andExpect(status().isBadRequest());
    }

    @Test
    void uneTacheInconnueRenvoie404() throws Exception {
        mvc.perform(delete("/api/tasks/99999")).andExpect(status().isNotFound());
    }

    @Test
    void lesInformationsDeVersionSontVisibles() throws Exception {
        mvc.perform(get("/api/info"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.environment").value("local"));
    }

    @Test
    void lesRoutesDeDemoSontAbsentesQuandDesactivees() throws Exception {
        mvc.perform(get("/api/demo/error")).andExpect(status().isNotFound());
    }
}
