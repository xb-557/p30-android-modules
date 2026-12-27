package org.teclast.p30.bypass;
import android.app.*;
import android.content.*;
import android.content.res.Configuration;
import android.os.*;
import android.view.*;
import android.widget.*;
import android.util.AtomicFile;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.util.Locale;

public class Main extends Activity {
    int foreground, accent;
    LinearLayout box;
    TextView info, message, status, hint;
    LinearLayout range;
    Button reread;
    TextView sampleState;
    long pendingRead;
    final String[] labels={"充电","旁路充电","区间充电"};
    final String[] detail={"交给原厂系统管理，保留温控和满电保护。",
        "接电时暂停电池充电。降至 20% 允许补电，回到 25% 后再次暂停。",
        "达到上限暂停，降到下限恢复。首次进入区间时允许充电。"};
    RadioGroup modes;
    EditText low, high;
    AtomicFile file;
    String[] keys={"stock","bypass","window"};
    int dp(int x){return Math.round(x*getResources().getDisplayMetrics().density);}
    TextView text(String s,int size) {
        TextView v=new TextView(this);
        v.setTextSize(size); v.setTextColor(foreground); v.setText(s);
        v.setPadding(0,dp(10),0,dp(10)); box.addView(v); return v;
    }
    EditText field(String label,int value){
        text(label,16);
        EditText v=new EditText(this);
        v.setTextColor(foreground);
        v.setBackgroundTintList(android.content.res.ColorStateList.valueOf(accent));
        v.setInputType(2); v.setSingleLine(); v.setText(""+value);
        box.addView(v); return v;
    }
    void syncFields(){
        boolean enabled=modes.getCheckedRadioButtonId()==3;
        range.setVisibility(enabled?View.VISIBLE:View.GONE);
        hint.setText(detail[modes.getCheckedRadioButtonId()-1]);
    }
    protected void onCreate(Bundle b){
        int uiMode=getResources().getConfiguration().uiMode;
        boolean dark=(uiMode & Configuration.UI_MODE_NIGHT_MASK)==Configuration.UI_MODE_NIGHT_YES;
        setTheme(dark ? android.R.style.Theme_Material_NoActionBar
                      : android.R.style.Theme_Material_Light_NoActionBar);
        super.onCreate(b);
        int background=dark ? 0xff000000 : 0xffffffff;
        foreground=dark ? 0xffedf5f3 : 0xff18343c;
        accent=dark ? 0xff76e3ce : 0xff006c60;
        getWindow().setBackgroundDrawable(new android.graphics.drawable.ColorDrawable(background));
        int bars=WindowInsetsController.APPEARANCE_LIGHT_STATUS_BARS
                | WindowInsetsController.APPEARANCE_LIGHT_NAVIGATION_BARS;
        ScrollView scroll=new ScrollView(this);
        box=new LinearLayout(this); box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(dp(26),dp(42),dp(26),dp(56));
        scroll.addView(box); setContentView(scroll);
        WindowInsetsController controller=getWindow().getInsetsController();
        if(controller!=null)controller.setSystemBarsAppearance(dark ? 0 : bars,bars);
        scroll.setBackgroundColor(background);
        scroll.setFillViewport(true);
        text("P30 充电设置",28);
        info=text("",21); info.setTextColor(accent);
        file=new AtomicFile(new File(createDeviceProtectedStorageContext().getFilesDir(),"mode"));
        int choice=0,l=60,h=85;
        try{
            String[] data=new String(file.readFully(),StandardCharsets.US_ASCII).trim().split(" ");
            l=Integer.parseInt(data[1]); h=Integer.parseInt(data[2]);
            for(int i=0;i<3;i++)if(keys[i].equals(data[0]))choice=i;
        }catch(Exception ignored){}
        modes=new RadioGroup(this);
        status=text("",15);
        status.setTextColor(dark ? 0xffb1c9c4 : 0xff42626b);
        reread=new Button(this);
        reread.setText("重新读取电池电量");
        reread.setTextColor(accent);
        reread.setOnClickListener(v->requestRead());
        box.addView(reread);
        sampleState=text("",14);
        if(b!=null)pendingRead=b.getLong("pendingRead");
        text("充电模式",19);
        modes.setOrientation(getResources().getConfiguration().screenWidthDp>=500?
            LinearLayout.HORIZONTAL:LinearLayout.VERTICAL);
        for(int i=0;i<3;i++){
            RadioButton r=new RadioButton(this); r.setId(i+1);
            r.setText(labels[i]); r.setTextSize(17); r.setMinHeight(dp(52)); r.setTextColor(foreground);
            r.setButtonTintList(android.content.res.ColorStateList.valueOf(accent));
            r.setPadding(dp(3),0,dp(14),0); modes.addView(r);
        }
        box.addView(modes);
        modes.check(b==null ? choice+1 : b.getInt("mode",choice+1));
        hint=text("",15);
        LinearLayout parent=box;
        range=new LinearLayout(this);
        range.setOrientation(LinearLayout.VERTICAL);
        box.addView(range);
        box=range;
        low=field("恢复充电（%）",l); high=field("暂停充电（%）",h);
        if(b!=null){
            low.setText(b.getString("low",low.getText().toString()));
            high.setText(b.getString("high",high.getText().toString()));
        }
        box=parent;
        modes.setOnCheckedChangeListener((g,id)->syncFields()); syncFields();
        Button apply=new Button(this); apply.setText("应用充电策略"); apply.setTextColor(dark ? 0xff00382f : 0xffffffff);
        apply.setBackgroundTintList(android.content.res.ColorStateList.valueOf(accent)); box.addView(apply);
        message=text("",15);
        apply.setOnClickListener(v->save());
        text("状态栏和区间判断使用校正电量。原厂系统仍按系统电量执行低电量保护。系统电量 ≤20% 时允许补电。外部供电不足时，旁路模式下电池仍可能放电。",15);
    }
    @Override protected void onSaveInstanceState(Bundle state){
        super.onSaveInstanceState(state);
        state.putLong("pendingRead",pendingRead);
        state.putInt("mode",modes.getCheckedRadioButtonId());
        state.putString("low",low.getText().toString());
        state.putString("high",high.getText().toString());
    }
    String[] fresh(String key,int count){
        try{
            String value=android.provider.Settings.Global.getString(getContentResolver(),key);
            if(value==null)return null;
            String[] a=value.split(":");
            if(a.length!=count||!a[0].equals(android.provider.Settings.Global.getString(getContentResolver(),"boot_count")))return null;
            long age=SystemClock.elapsedRealtime()/1000-Long.parseLong(a[1]);
            if(age>=0&&age<=165)return a;
        }catch(RuntimeException ignored){}
        return null;
    }
    void requestRead(){
        AtomicFile request=new AtomicFile(new File(createDeviceProtectedStorageContext().getFilesDir(),"refresh"));
        long token=SystemClock.elapsedRealtime();
        FileOutputStream out=null;
        try{
            out=request.startWrite();
            out.write((token+"\n").getBytes(StandardCharsets.US_ASCII));
            request.finishWrite(out);
            pendingRead=token;
            info.removeCallbacks(refresh);
            refresh.run();
        }catch(IOException e){
            request.failWrite(out);
            sampleState.setText("无法请求重新读取，请重试");
        }
    }
    void save(){
        int l=60,h=85;
        int i=modes.getCheckedRadioButtonId()-1;
        try{
            l=Integer.parseInt(low.getText().toString()); h=Integer.parseInt(high.getText().toString());
            if(l<25||h>100||h-l<5)throw new NumberFormatException();
        }catch(NumberFormatException e){
            if(i==2){message.setText("请填写 25 至 100 的整数，上限至少比下限高 5。");return;}
            l=60; h=85;
        }
        FileOutputStream f=null;
        try{
            f=file.startWrite();
            f.write((keys[i]+" "+l+" "+h+"\n").getBytes(StandardCharsets.US_ASCII));
            file.finishWrite(f);
            message.setText("已保存。模块运行时约 8 秒内检查新设置。");
        }catch(IOException e){file.failWrite(f); message.setText("保存失败，请重试。");}
    }
    Runnable refresh=new Runnable(){
        public void run(){
            Intent i=registerReceiver(null,new IntentFilter(Intent.ACTION_BATTERY_CHANGED));
            int ma=((BatteryManager)getSystemService(BATTERY_SERVICE)).getIntProperty(BatteryManager.BATTERY_PROPERTY_CURRENT_NOW);
            String[] sample=fresh("p30_fgu_sample",3), svc=fresh("p30_charge_service",6);
            String gauge="等待模块";
            if(sample!=null && sample[2].matches("100|[0-9]{1,2}"))gauge=sample[2]+"%";
            if(i!=null){
                info.setText(String.format(Locale.CHINA,"校正电量 %s    系统 %d%%",gauge,i.getIntExtra("level",0)));
                String mode="模块未响应，请检查 Magisk";
                if(svc!=null)for(int k=0;k<keys.length;k++)if(keys[k].equals(svc[2]))
                    mode="当前策略  "+labels[k]+("1".equals(svc[3])?" · 已请求暂停充电":"");
                int st=i.getIntExtra("status",-1);
                String actual=i.getIntExtra("plugged",0)==0?"未接电":st==BatteryManager.BATTERY_STATUS_CHARGING?"正在充电":st==BatteryManager.BATTERY_STATUS_FULL?"已充满":"已接电";
                if(svc!=null && svc[4].matches("[0-9]{1,4}"))
                    mode+=String.format(Locale.CHINA,"\n原始电量计 %.1f%%（仅供参考）",Integer.parseInt(svc[4])/10.0);
                if(svc!=null)mode+=" · "+("counter".equals(svc[5])?"累计电量校正":"ocv".equals(svc[5])?"电压估算":"fgu".equals(svc[5])?"电量计":"系统回退");
                status.setText(actual+"   ·   "+(ma==Integer.MIN_VALUE?"电流未知":(ma/1000)+" mA")+"\n"+mode);
            }
            if(pendingRead!=0){
                String ack=android.provider.Settings.Global.getString(getContentResolver(),"p30_refresh_ack");
                if(sample!=null && (sample[0]+":"+pendingRead).equals(ack)){
                    sampleState.setText("已重新读取 · "+gauge);
                    pendingRead=0;
                }else if(SystemClock.elapsedRealtime()-pendingRead>=16000){
                    sampleState.setText("读取超时，请确认电量模块已更新至 2.2 并启用");
                    pendingRead=0;
                }else sampleState.setText("正在读取电量计…");
            }else if(sample!=null){
                long age=SystemClock.elapsedRealtime()/1000-Long.parseLong(sample[1]);
                sampleState.setText("最近采样 · "+age+" 秒前");
            }else sampleState.setText("等待电量模块");
            reread.setEnabled(pendingRead==0);
            info.postDelayed(this,pendingRead==0?2500:500);
        }
    };
    protected void onResume(){super.onResume(); refresh.run();}
    protected void onPause(){info.removeCallbacks(refresh); super.onPause();}
}
