using ToDo.Domain.Entities;
using ToDo.Application.Repositories;

namespace ToDo.Application.Services;

public class ToDoService : IToDoService
{
    private readonly IToDoRepository _repository;

    public ToDoService(IToDoRepository repository)
    {
        _repository = repository;
    }

    public Task<IEnumerable<ToDoItem>> GetAllAsync(CancellationToken cancellationToken = default)
    {
        return _repository.GetAllAsync(cancellationToken);
    }
}
