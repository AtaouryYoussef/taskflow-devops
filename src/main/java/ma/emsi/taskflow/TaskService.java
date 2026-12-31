package ma.emsi.taskflow;

import java.util.List;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** Règles métier. Les logs écrits ici sont visibles dans Grafana (Loki). */
@Service
@Transactional
public class TaskService {

    private static final Logger log = LoggerFactory.getLogger(TaskService.class);

    private final TaskRepository repository;

    public TaskService(TaskRepository repository) {
        this.repository = repository;
    }

    @Transactional(readOnly = true)
    public List<Task> list() {
        return repository.findAllByOrderByIdDesc();
    }

    public Task create(String title) {
        Task task = repository.save(new Task(title.trim()));
        log.info("Tâche créée id={}", task.getId());
        return task;
    }

    public Task changeStatus(Long id, TaskStatus status) {
        Task task = repository.findById(id).orElseThrow(() -> new TaskNotFoundException(id));
        task.setStatus(status);
        log.info("Tâche modifiée id={} statut={}", id, status);
        return task;
    }

    public void delete(Long id) {
        if (!repository.existsById(id)) {
            throw new TaskNotFoundException(id);
        }
        repository.deleteById(id);
        log.info("Tâche supprimée id={}", id);
    }
}
