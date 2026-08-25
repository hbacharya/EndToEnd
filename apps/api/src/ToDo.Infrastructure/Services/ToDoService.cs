using ToDo.Application.Services;
using ToDo.Domain.Entities;

namespace ToDo.Infrastructure.Services;

public class ToDoService : IToDoService
{
    public Task<IEnumerable<ToDoItem>> GetAllAsync(CancellationToken cancellationToken = default)
    {
        IEnumerable<ToDoItem> empty = new List<ToDoItem>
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
        return Task.FromResult(empty);
    }
}