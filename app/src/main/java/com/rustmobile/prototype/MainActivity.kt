package com.rustmobile.prototype

import android.app.Activity
import android.os.Bundle
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min

class MainActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        window.decorView.systemUiVisibility = (
            View.SYSTEM_UI_FLAG_FULLSCREEN or View.SYSTEM_UI_FLAG_HIDE_NAVIGATION or
            View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY or View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN or
            View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION or View.SYSTEM_UI_FLAG_LAYOUT_STABLE
        )
        setContentView(GameView(this))
    }
}

private class GameView(context: android.content.Context) : View(context) {
    private val p = Paint(Paint.ANTI_ALIAS_FLAG)
    private var yaw = 0f
    private var moveX = 0f
    private var moveY = 0f
    private var joyX = 85f
    private var joyY = 395f
    private var joyActive = false
    private var lookActive = false
    private var lastLookX = 0f
    private var ammo = 24
    private var reserve = 120
    private var health = 100
    private var selected = 0
    private var recoil = 0f
    private var muzzle = 0
    private var inventory = false
    private var hitCount = 0
    private var message = "ПОЛИГОН • ПРОТОТИП 0.1"
    private var messageTime = 0

    private fun color(col: Int) { p.color = col; p.style = Paint.Style.FILL; p.strokeWidth = 2f }
    private fun rect(c: Canvas, l: Float, t: Float, r: Float, b: Float, col: Int) {
        color(col); c.drawRect(l, t, r, b, p)
    }
    private fun round(c: Canvas, l: Float, t: Float, r: Float, b: Float, radius: Float, col: Int) {
        color(col); c.drawRoundRect(RectF(l,t,r,b), radius, radius, p)
    }
    private fun line(c: Canvas, x1: Float, y1: Float, x2: Float, y2: Float, col: Int, sw: Float = 2f) {
        color(col); p.strokeWidth = sw; c.drawLine(x1,y1,x2,y2,p)
    }
    private fun poly(c: Canvas, pts: FloatArray, col: Int) {
        color(col); val path = Path(); path.moveTo(pts[0],pts[1])
        var i=2; while(i<pts.size){ path.lineTo(pts[i],pts[i+1]); i+=2 }
        path.close(); c.drawPath(path,p)
    }
    private fun text(c: Canvas, s: String, x: Float, y: Float, size: Float, col: Int, bold: Boolean = false) {
        color(col); p.textSize=size; p.typeface=if(bold) android.graphics.Typeface.create("sans-serif",1) else android.graphics.Typeface.create("sans-serif",0)
        c.drawText(s,x,y,p)
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val w=width.toFloat(); val h=height.toFloat()
        if(w<=0f || h<=0f) return
        val scale = min(w/900f,h/500f)
        canvas.save(); canvas.scale(scale,scale)
        val sw=w/scale; val sh=h/scale
        drawWorld(canvas,sw,sh)
        drawWeapon(canvas,sw,sh)
        drawHud(canvas,sw,sh)
        if(inventory) drawInventory(canvas,sw,sh)
        if(messageTime>0){ text(canvas,message,sw*0.5f-100f,sh*0.20f,15f,Color.WHITE,true); messageTime-- }
        if(muzzle>0) muzzle--
        if(recoil>0f) recoil=max(0f,recoil-0.7f)
        canvas.restore()
        postInvalidateDelayed(33)
    }

    private fun drawWorld(c: Canvas,w:Float,h:Float) {
        val horizon=h*0.43f
        rect(c,0f,0f,w,horizon,Color.rgb(105,145,166))
        rect(c,0f,horizon,w,h,Color.rgb(83,91,75))
        poly(c,floatArrayOf(0f,horizon+22,120f,horizon-22,250f,horizon+18,390f,horizon-28,540f,horizon+15,700f,horizon-20,w,horizon+20,w,horizon+70,0f,horizon+70),Color.rgb(74,91,78))
        poly(c,floatArrayOf(w*.25f,horizon,w*.75f,horizon,w,h,w*0f,h),Color.rgb(116,116,105))
        val shift=(yaw*0.8f)%w
        for(i in -1..2){
            val x=i*w*.38f-shift
            drawBuilding(c,x,horizon,w*.24f,h*.48f,Color.rgb(99,101,96))
            drawBuilding(c,x+w*.22f,horizon,w*.16f,h*.34f,Color.rgb(125,119,103))
        }
        for(i in 0..5){
            val yy=horizon+(h-horizon)*(i/5f)
            line(c,w*.5f-(yy-horizon)*.42f,yy,w*.5f+(yy-horizon)*.42f,yy,Color.argb(80,240,235,205),1.2f)
        }
        val bx=w*.53f + yaw*1.6f
        drawBot(c,bx,h*.60f,1f)
        val cx=w*.5f; val cy=h*.47f
        line(c,cx-12,cy,cx-4,cy,Color.WHITE,2f); line(c,cx+4,cy,cx+12,cy,Color.WHITE,2f)
        line(c,cx,cy-12,cx,cy-4,Color.WHITE,2f); line(c,cx,cy+4,cx,cy+12,Color.WHITE,2f)
    }

    private fun drawBuilding(c:Canvas,x:Float,base:Float,bw:Float,bh:Float,col:Int) {
        val top=base-bh
        poly(c,floatArrayOf(x,base,x,top+18,x+bw*.78f,top,x+bw,top+12,x+bw,base),col)
        poly(c,floatArrayOf(x+bw*.78f,top,x+bw,top+12,x+bw,base,x+bw*.78f,base),Color.rgb(64,68,66))
        for(row in 0..2) for(coli in 0..2) {
            val xx=x+12+coli*(bw*.22f); val yy=top+28+row*(bh*.23f)
            rect(c,xx,yy,xx+bw*.12f,yy+bh*.10f,Color.rgb(44,55,57))
        }
        rect(c,x+bw*.39f,base-38,x+bw*.54f,base,Color.rgb(54,52,47))
    }

    private fun drawBot(c:Canvas,x:Float,feet:Float,s:Float) {
        val head=22f*s; val bodyW=28f*s
        color(Color.rgb(38,113,177)); c.drawCircle(x,feet-78*s,head,p)
        round(c,x-bodyW/2,feet-56*s,x+bodyW/2,feet-15*s,5f,Color.rgb(37,103,166))
        line(c,x-9*s,feet-16*s,x-13*s,feet,Color.rgb(25,49,66),7*s)
        line(c,x+9*s,feet-16*s,x+13*s,feet,Color.rgb(25,49,66),7*s)
        line(c,x-bodyW/2,feet-48*s,x-28*s,feet-24*s,Color.rgb(28,78,129),7*s)
        line(c,x+bodyW/2,feet-48*s,x+28*s,feet-24*s,Color.rgb(28,78,129),7*s)
        rect(c,x-12*s,feet-82*s,x-6*s,feet-78*s,Color.WHITE)
        rect(c,x+6*s,feet-82*s,x+12*s,feet-78*s,Color.WHITE)
    }

    private fun drawWeapon(c:Canvas,w:Float,h:Float) {
        c.save(); c.translate(w*.70f,h*.80f+recoil*1.4f)
        poly(c,floatArrayOf(-35f,65f,-23f,-28f,28f,-36f,53f,65f),Color.rgb(35,38,38))
        poly(c,floatArrayOf(-12f,-27f,-6f,-78f,18f,-82f,28f,-30f),Color.rgb(67,72,70))
        rect(c,-4f,-84f,19f,-113f,Color.rgb(26,29,29))
        rect(c,-16f,8f,12f,70f,Color.rgb(47,51,48))
        poly(c,floatArrayOf(-30f,60f,-5f,55f,7f,104f,-21f,110f),Color.rgb(30,33,32))
        rect(c,-22f,-20f,27f,-12f,Color.rgb(20,22,22))
        if(muzzle>0) poly(c,floatArrayOf(-7f,-113f,5f,-143f,18f,-113f,7f,-125f),Color.rgb(255,209,77))
        c.restore()
    }

    private fun drawHud(c:Canvas,w:Float,h:Float) {
        round(c,14f,12f,220f,43f,8f,Color.argb(170,10,14,14))
        text(c,"RUST MOBILE",25f,33f,16f,Color.WHITE,true)
        text(c,"HP $health",w-150f,29f,15f,Color.rgb(120,235,130),true)
        text(c,"AMMO  $ammo / $reserve",w-150f,49f,12f,Color.WHITE)
        val slot=52f; val start=w*.5f-slot*2.5f; val y=h-65f
        for(i in 0..4) {
            val x=start+i*(slot+5f)
            round(c,x,y,x+slot,y+slot,7f,if(i==selected) Color.argb(230,197,158,76) else Color.argb(190,17,20,20))
            text(c,if(i==0) "AK" else if(i==1) "P" else if(i==2) "AX" else if(i==3) "?" else "B",x+15f,y+33f,17f,Color.WHITE,true)
            text(c,"${i+1}",x+5f,y+13f,10f,Color.LTGRAY)
        }
        color(Color.argb(65,255,255,255)); c.drawCircle(85f,h-105f,49f,p)
        color(Color.argb(130,210,215,210)); c.drawCircle(if(joyActive) joyX else 85f,if(joyActive) joyY else h-105f,20f,p)
        actionButton(c,w-82f,h-110f,"FIRE",Color.rgb(156,58,47))
        actionButton(c,w-170f,h-58f,"R",Color.rgb(58,74,68))
        actionButton(c,w-270f,h-58f,"BAG",Color.rgb(48,57,65))
    }

    private fun actionButton(c:Canvas,x:Float,y:Float,label:String,col:Int) {
        color(Color.argb(210, col shr 16 and 255,col shr 8 and 255,col and 255))
        c.drawCircle(x,y,34f,p)
        color(Color.WHITE); p.textSize=if(label=="FIRE") 12f else 13f; p.typeface=android.graphics.Typeface.DEFAULT_BOLD
        val tw=p.measureText(label); c.drawText(label,x-tw/2,y+5f,p)
    }

    private fun drawInventory(c:Canvas,w:Float,h:Float) {
        rect(c,0f,0f,w,h,Color.argb(165,0,0,0))
        round(c,w*.22f,h*.12f,w*.78f,h*.88f,12f,Color.rgb(31,35,34))
        text(c,"ИНВЕНТАРЬ",w*.26f,h*.20f,22f,Color.WHITE,true)
        text(c,"РЮКЗАК",w*.26f,h*.28f,13f,Color.LTGRAY,true)
        for(i in 0..11) {
            val x=w*.26f+(i%4)*75f; val y=h*.33f+(i/4)*70f
            round(c,x,y,x+62f,y+58f,5f,Color.rgb(53,59,56))
            if(i==0) text(c,"AK",x+17f,y+35f,16f,Color.WHITE,true)
            if(i==1) text(c,"AMMO",x+8f,y+35f,11f,Color.WHITE,true)
        }
        text(c,"Нажми BAG, чтобы закрыть",w*.26f,h*.82f,12f,Color.LTGRAY)
    }

    override fun onTouchEvent(e:MotionEvent):Boolean {
        val scale=min(width/900f,height/500f)
        val x=e.x/scale; val y=e.y/scale; val w=width/scale; val h=height/scale
        when(e.actionMasked) {
            MotionEvent.ACTION_DOWN, MotionEvent.ACTION_POINTER_DOWN -> {
                if(inventory) { inventory=false; invalidate(); return true }
                if(x < w*.30f && y > h*.55f) {
                    joyActive=true; joyX=x; joyY=y
                } else if(x>w-125f && y>h-165f) shoot()
                else if(x>w-215f && y>h-100f) reload()
                else if(x>w-315f && y>h-100f) inventory=true
                else if(y>h-80f && x>w*.35f && x<w*.65f) {
                    val slotW=57f; selected=((x-(w*.5f-142f))/slotW).toInt().coerceIn(0,4)
                } else { lookActive=true; lastLookX=x }
                invalidate(); return true
            }
            MotionEvent.ACTION_MOVE -> {
                for(i in 0 until e.pointerCount) {
                    val px=e.getX(i)/scale; val py=e.getY(i)/scale
                    if(joyActive && px<w*.35f && py>h*.5f) {
                        joyX=px; joyY=py
                        moveX=((px-85f)/48f).coerceIn(-1f,1f)
                        moveY=((py-(h-105f))/48f).coerceIn(-1f,1f)
                    } else if(lookActive && px>w*.30f && py<h-80f) {
                        yaw += (px-lastLookX)*0.45f
                        lastLookX=px
                    }
                }
                invalidate(); return true
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_POINTER_UP, MotionEvent.ACTION_CANCEL -> {
                joyActive=false; moveX=0f; moveY=0f; lookActive=false; invalidate(); return true
            }
        }
        return true
    }

    private fun shoot() {
        if(ammo<=0) { message="НЕТ ПАТРОНОВ — НАЖМИ R"; messageTime=70; return }
        ammo--; recoil=12f; muzzle=3
        if(abs(yaw)<22f) { hitCount++; message="ПОПАДАНИЕ • $hitCount"; messageTime=35 }
        invalidate()
    }
    private fun reload() {
        if(reserve<=0 || ammo==24) return
        val n=min(24-ammo,reserve); ammo+=n; reserve-=n
        message="ПЕРЕЗАРЯДКА"; messageTime=40
    }
}
