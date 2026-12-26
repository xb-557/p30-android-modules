package p30.ui;
import de.robv.android.xposed.*;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import android.view.View;
import android.provider.Settings.Global;
import android.os.SystemClock;
import java.lang.reflect.Method;
import java.lang.ref.WeakReference;

public class Hook implements IXposedHookLoadPackage {
 static class Meter implements Runnable {
  final WeakReference<View> view;
  final Method method;
  int original, shown;
  boolean plugged, pending;
  Meter(View v,Method m){view=new WeakReference<>(v);method=m;}
  int read(View v){
   try{
    android.content.ContentResolver c=v.getContext().getContentResolver();
    String s=Global.getString(c,"p30_fgu_sample");
    if(s==null)return original;
    String[] a=s.split(":");
    if(a.length!=3 || !a[0].equals(Global.getString(c,"boot_count")))return original;
    long age=SystemClock.elapsedRealtime()/1000-Long.parseLong(a[1]);
    int level=Integer.parseInt(a[2]);
    if(age>=0 && age<=165 && level>=0 && level<=100)return level;
   }catch(Exception ignored){}
   return original;
  }
  void schedule(View v){if(!pending)pending=v.postDelayed(this,15000);}
  public void run(){
   pending=false;
   View v=view.get();
   if(v==null || !v.isAttachedToWindow())return;
   try{
    int next=read(v);
    if(next!=shown){
     XposedBridge.invokeOriginalMethod(method,v,new Object[]{next,plugged});
     shown=next;
    }
    schedule(v);
   }catch(Throwable e){android.util.Log.w("P30Battery",e.toString());}
  }
 }
 public void handleLoadPackage(XC_LoadPackage.LoadPackageParam p){
  if(!"com.android.systemui".equals(p.packageName))return;
  XposedHelpers.findAndHookMethod("com.android.systemui.battery.BatteryMeterView",p.classLoader,"onBatteryLevelChanged",int.class,boolean.class,new XC_MethodHook(){
   protected void beforeHookedMethod(MethodHookParam m){
    View v=(View)m.thisObject;
    Meter t=(Meter)XposedHelpers.getAdditionalInstanceField(v,"p30meter");
    if(t==null){
     t=new Meter(v,(Method)m.method);
     XposedHelpers.setAdditionalInstanceField(v,"p30meter",t);
    }
    t.original=(Integer)m.args[0];
    t.plugged=(Boolean)m.args[1];
    t.shown=t.read(v);
    t.schedule(v);
    m.args[0]=t.shown;
   }
  });
 }
}
