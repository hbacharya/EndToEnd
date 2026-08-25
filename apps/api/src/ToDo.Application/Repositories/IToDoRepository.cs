using ToDo.Domain.Entities;

namespace ToDo.Application.Repositories;

public interface IToDoRepository
{
    Task<IEnumerable<ToDoItem>> GetAllAsync(CancellationToken cancellationToken = default);
}
