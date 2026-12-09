using AssettoServer.Server.Plugin;
using Autofac;
using Microsoft.Extensions.Hosting;

namespace SonmezCarSwitchPlugin;

public class CarSwitchModule : AssettoServerModule<CarSwitchConfiguration>
{
    protected override void Load(ContainerBuilder builder)
    {
        builder.RegisterType<CarSwitchPlugin>().AsSelf().As<IHostedService>().SingleInstance();
    }
}
