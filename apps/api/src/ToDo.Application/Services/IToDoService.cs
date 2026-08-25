using ToDo.Domain.Entities;

namespace ToDo.Application.Services;

public interface IToDoService
{
    Task<IEnumerable<ToDoItem>> GetAllAsync(CancellationToken cancellationToken = default);
}