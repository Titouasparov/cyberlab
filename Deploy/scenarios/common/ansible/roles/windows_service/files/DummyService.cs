// Dummy Windows service: it starts, stops and does nothing in between. Only there so that the lab has a
// service. Compiled on the target by the windows_service role, with the csc.exe of the .NET Framework
using System.ServiceProcess;

public class DummyService : ServiceBase
{
    public DummyService()
    {
        AutoLog = false;  // would need an event log source, which only an administrator can create
        CanStop = true;
    }

    // Must return quickly: the service stays "Running" until it is stopped
    protected override void OnStart(string[] args) { }

    protected override void OnStop() { }

    public static void Main()
    {
        ServiceBase.Run(new DummyService());
    }
}
