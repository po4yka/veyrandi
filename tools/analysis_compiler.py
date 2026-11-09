"""Read actual Swift compiler invocations and their source response files."""
import pathlib
import shlex

# Each forwards its next argument to a linker; that argument is never a Swift input or response file.
LINKER_FORWARDING = ('-Xlinker', '-Xclang-linker')


def expand(arguments, root):
    result = []
    pending = [(argument, ()) for argument in reversed(arguments)]
    while pending:
        argument, ancestry = pending.pop()
        if argument in LINKER_FORWARDING:
            if not pending:
                raise ValueError('Missing Swift linker forwarding argument.')
            operand, _ = pending.pop()
            result.extend((argument, operand))
            continue
        response = None
        if argument.startswith('@'):
            response = argument[1:]
        elif argument == '-filelist':
            if not pending:
                raise ValueError('Missing Swift compiler file-list argument.')
            response, _ = pending.pop()
        if response is not None:
            path = pathlib.Path(response)
            path = (path if path.is_absolute() else root / path).resolve()
            if path in ancestry:
                raise ValueError(f'Cyclic Swift compiler response file: {path}')
            pending.extend((value, (*ancestry, path)) for value in reversed(shlex.split(path.read_text())))
        else:
            result.append(argument)
    return result


def driver_arguments(arguments):
    """Linker operands cannot supply Swift source or platform evidence."""
    values = iter(arguments)
    for value in values:
        if value in LINKER_FORWARDING:
            if next(values, None) is None:
                raise ValueError('Missing Swift linker forwarding argument.')
        else:
            yield value


def invocations(log, root):
    for line in log.splitlines():
        if '/swiftc ' not in line and '/swift-frontend ' not in line:
            continue
        arguments = expand(shlex.split(line), root)
        sources = {(pathlib.Path(value) if pathlib.Path(value).is_absolute() else root / value).resolve()
                   for value in driver_arguments(arguments) if value.endswith('.swift')}
        yield arguments, sources


def option(arguments, name):
    arguments = list(driver_arguments(arguments))
    try:
        return arguments[arguments.index(name) + 1]
    except (ValueError, IndexError):
        return ''
