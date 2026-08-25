using ToDo.Domain.Entities;
using ToDo.Application.Repositories;

namespace ToDo.Infrastructure.Repositories;

public class ToDoRepository : IToDoRepository
{
    public Task<IEnumerable<ToDoItem>> GetAllAsync(CancellationToken cancellationToken = default)
    {
        IEnumerable<ToDoItem> todos = new List<ToDoItem>
        {
            new ToDoItem
            {
                Id = Guid.NewGuid(),
                Title = "Sample Todo 1"
            },
            new ToDoItem
            {
                Id = Guid.NewGuid(),
                Title = "Sample Todo 2"
            },
            new ToDoItem
            {
                Id = Guid.NewGuid(),
                Title = "Sample Todo 3"
            },
            new ToDoItem
            {
                Id = Guid.NewGuid(),
                Title = "Sample Todo 4"
            },
            new ToDoItem
            {
                Id = Guid.NewGuid(),
                Title = "Sample Todo 5"
            }
        };
        return Task.FromResult(todos);
    }
}
