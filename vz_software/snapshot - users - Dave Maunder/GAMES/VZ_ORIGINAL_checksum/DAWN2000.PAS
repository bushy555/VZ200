program DEBUG_to_INCLUDE__PAS;

uses graph, Crt,dos;

var
i,j,q:longint;
X: char;
Y: String;
textin: text;
textout: text;
flag1: integer;
z:char;
tmp: integer;
flag: integer;
junk: string;
count: integer;
count2: integer;

begin

   Writeln('Check sum for VZ Dawn Patrol dump!');
   Writeln;
{   if ParamCount = 0 then
      BEGIN
         Writeln('Usage: CHECK [ROM DUMP FILE] ');
         Writeln;
      END
   ELSE  }
      BEGIN
         tmp := 0;
         junk := 'DAWN.VZ';
         count := 2000;
         count2 := 767;
         flag1 := 0;
         Assign(textin, junk);
         Reset(textin);
         q := 0;
         flag1 := 1;
         writeln;
         writeln ('working...');
         while (flag1 = 1 ) do
            begin
                      {find current offset in data file}
               if tmp <= count2 then
                  begin
                     while tmp <= count2 do
                        begin
                           read(textin, z);
                           tmp := tmp + 1;
                           q := q + 1;
                        end;
                  end;

              for j := q to q + count do
                  begin
                     read (textin, X);
{                     writeln (ord(x),' ');}
                     i := i + ord(x);
                  end;
                  writeln (($7d00 + q),'   ',q,'-',q+count,' =  ',i);
                  q := q + (count + 1);
                  i := 0;

               if tmp > count2 then   {keypress after whenever}
                  begin
                     read(z);
                  end;

           end;
           writeln;
           writeln ('finished...');
         close (textin);
      end;
end.


{
******* THE BELOW CAN, sorry I will stop shouting, also be used for the
 above stuff. Does exact same stuff. Maybe a little bit slower, due to
 array looping and stuff. may be faster. who knows?

         for i := 0 to 15 do
            read (textin, X[i]);
         while not eof(textin) do
            begin
               if flag = 0 then
                  begin
                     Y := paramstr(3) + ' ';
                     write(textout,Y);
                     flag := 1;
                  end;
                  write (textout, 'db ');
                  for i := 0 to 15 do
                     begin
                        if (ord(X[i])< 10) then
                           write(textout, '00')
                        Else
                           if (ord(X[i])>9) and (ord(X[i])<100) then
                              write(textout, '0');
                        write (textout, ord (X[i]));
                        if (i < 15) then
                           write (textout, ', ');
                     end;
                  writeln (textout);
                  for i := 0 to 15 do
                     read (textin, X[i]);
            end;
         write (textout, 'db ');
         for i := 0 to 15 do
            begin
               if (ord(X[i])< 10) then
                  write(textout, '00')
               Else
                  if (ord(X[i])< 100) then
                     write(textout, '0');
               write (textout, ord (X[i]));
               if (i < 15) then
                  write (textout, ', ');
            end;
         writeln (textout);
}



