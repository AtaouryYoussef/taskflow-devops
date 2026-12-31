// Adresses relatives : la page fonctionne sous /, /recette/ et /dev/
const list = document.getElementById('tasks');
const message = document.getElementById('message');
const labels = { A_FAIRE: 'À faire', EN_COURS: 'En cours', TERMINEE: 'Terminée' };

async function call(path, method = 'GET', body) {
  const response = await fetch('api/' + path, {
    method,
    headers: body ? { 'Content-Type': 'application/json' } : {},
    body: body ? JSON.stringify(body) : undefined,
  });
  if (!response.ok) throw new Error('Erreur ' + response.status);
  return response.status === 204 ? null : response.json();
}

function render(tasks) {
  list.replaceChildren(...tasks.map((task) => {
    const item = document.createElement('li');
    item.className = task.status;
    const title = document.createElement('span');
    title.textContent = task.title;
    const select = document.createElement('select');
    select.setAttribute('aria-label', 'Statut');
    for (const [value, text] of Object.entries(labels)) {
      select.add(new Option(text, value, false, value === task.status));
    }
    select.onchange = () => run(() => call('tasks/' + task.id, 'PATCH', { status: select.value }));
    const remove = document.createElement('button');
    remove.className = 'del';
    remove.textContent = 'Supprimer';
    remove.onclick = () => run(() => call('tasks/' + task.id, 'DELETE'));
    item.append(title, select, remove);
    return item;
  }));
  message.textContent = tasks.length ? '' : 'Aucune tâche pour le moment.';
}

async function run(action) {
  try {
    await action();
    render(await call('tasks'));
  } catch (error) {
    message.textContent = error.message;
  }
}

document.getElementById('form').onsubmit = (event) => {
  event.preventDefault();
  const input = document.getElementById('title');
  run(async () => {
    await call('tasks', 'POST', { title: input.value });
    input.value = '';
  });
};

run(async () => {
  const info = await call('info');
  document.getElementById('info').textContent =
    `Environnement : ${info.environment} · version ${info.version} · pod ${info.pod}`;
});
