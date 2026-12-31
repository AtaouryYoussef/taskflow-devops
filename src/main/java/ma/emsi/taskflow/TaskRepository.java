package ma.emsi.taskflow;

import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

/** Spring Data écrit les requêtes SQL à notre place. */
public interface TaskRepository extends JpaRepository<Task, Long> {

    List<Task> findAllByOrderByIdDesc();
}
