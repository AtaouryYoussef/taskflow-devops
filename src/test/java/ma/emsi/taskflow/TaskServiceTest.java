package ma.emsi.taskflow;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.util.Optional;
import org.junit.jupiter.api.Test;

/** Tests unitaires : le service seul, avec une fausse base de données (mock). */
class TaskServiceTest {

    private final TaskRepository repository = mock(TaskRepository.class);
    private final TaskService service = new TaskService(repository);

    @Test
    void uneNouvelleTacheEstAFaireEtSonTitreEstNettoye() {
        when(repository.save(any(Task.class))).thenAnswer(call -> call.getArgument(0));

        Task task = service.create("  Écrire le rapport  ");

        assertThat(task.getTitle()).isEqualTo("Écrire le rapport");
        assertThat(task.getStatus()).isEqualTo(TaskStatus.A_FAIRE);
        assertThat(task.getCreatedAt()).isNotNull();
    }

    @Test
    void leStatutPeutChanger() {
        when(repository.findById(1L)).thenReturn(Optional.of(new Task("Tester")));

        assertThat(service.changeStatus(1L, TaskStatus.TERMINEE).getStatus())
                .isEqualTo(TaskStatus.TERMINEE);
    }

    @Test
    void modifierUneTacheInconnueEchoue() {
        when(repository.findById(9L)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> service.changeStatus(9L, TaskStatus.EN_COURS))
                .isInstanceOf(TaskNotFoundException.class)
                .hasMessageContaining("9");
    }

    @Test
    void supprimerUneTacheInconnueNeToucheRien() {
        when(repository.existsById(9L)).thenReturn(false);

        assertThatThrownBy(() -> service.delete(9L)).isInstanceOf(TaskNotFoundException.class);
        verify(repository, never()).deleteById(9L);
    }
}
