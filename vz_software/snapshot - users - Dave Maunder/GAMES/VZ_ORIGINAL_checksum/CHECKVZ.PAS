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
flag: integer;
junk: string;
count: integer;

begin

   Writeln('Check sum for VZ ROM dump!');
   Writeln;
{   if ParamCount = 0 then
      BEGIN
         Writeln('Usage: CHECK [ROM DUMP FILE] ');
         Writeln;
      END
   ELSE  }
      BEGIN
         junk := 'DAWN.VZ';
         count := 100;
         flag1 := 0;
{        Assign(textin, paramstr(1));}
         Assign(textin, junk);
         Reset(textin);
         q := 0;
         flag1 := 1;
         flag := 1;
         writeln;
         q := 0;
{         q := 750;          }
         writeln ('working...');
         while (flag1 = 1 ) do

            begin
              for j := q to q + count do

                  begin
                     read (textin, X);
{                     writeln (j,' ',q,' ',ord(x),' ');}
                     i := i + ord(x);
                  end;
                  writeln;
                  writeln (($7d00 + q),'   ',q,'-',q+count,' =  ',i);
                  q := q + (count + 1);
                  i := 0;
if q >= 000 then
                  read(z);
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



