using Microsoft.AspNetCore.Mvc;
using ToDo.Application.Services;
using ToDo.Domain.Entities;

namespace ToDo.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
public class TodosController : ControllerBase
{
    private readonly IToDoService _service;

    public TodosController(IToDoService service)
    {
        _service = service;
    }

    [HttpGet]
    public async Task<IEnumerable<ToDoItem>> Get(CancellationToken cancellationToken)
    {
        return await _service.GetAllAsync(cancellationToken);
    }
}