let s:jobname="make"
let s:ended=0
let s:ret=0

function! makeawesome#make(...) abort
	let l:target=""
	if a:0>0
		let l:target=" ".a:1
	endif
	let s:jobname=&makeprg.l:target
	cclose
	99wincmd l
	belowright call term_start(s:jobname,{
				\ "exit_cb": function("s:term_end"),
				\ "norestore": 1,
				\ "term_rows": 10,
				\ })
	autocmd BufEnter <buffer> if s:ended | call s:write_qf() | endif
	let b:makeawesome=1
	let s:ended=0
	let s:ret=0
	call setqflist([],"r",{ "title": ":".s:jobname, "lines": [] })
endfunction

function! s:term_end(_info,ret) abort
	let s:ended=1
	let s:ret=a:ret
	call timer_start(50,{ -> s:write_qf() })
endfunction

function! s:write_qf() abort
	if !exists("b:makeawesome")
		return
	endif
	let l:lines=getline(0,"$")
	silent cexpr join(l:lines,"\n")
	call setqflist([],"r",{ "title": ":".s:jobname })
	quit
	silent copen
	let l:n=0
	let l:regerr='\^\~\|\~\^'
	let l:lines=getline(0,"$")
	for l:line in l:lines
		let l:n+=1

		" Squiggly
		let l:start=match(l:line,l:regerr)
		if l:start>=0
			let l:len=strlen(matchstr(strpart(l:line,l:start),'[\^~]\+'))
			call matchaddpos("Error",[[l:n-1,l:start+1,l:len]])
			call matchaddpos("Error",[[l:n,l:start+1,l:len]])
		endif

		" Function names
		let l:idx=stridx(l:line,"function")
		if l:idx>=0
			let l:start=l:idx+9
			let l:len=stridx(strpart(l:line,l:start),':')
			if l:len<0
				let l:len=stridx(strpart(l:line,l:start),'(')
			endif
			if l:len>=0
				call matchaddpos("Function",[[l:n,l:start+1,l:len]])
			endif
		endif

		" Line numbers
		let l:start=match(l:line,'\v^(\|\|)?\s+\d+  ?\|')
		if l:start==0
			let l:start=stridx(l:line,' ')
			let l:len=stridx(l:line,'|',l:start)-l:start
			call matchaddpos("LineNr",[[l:n,l:start+1,l:len]])
		endif
	endfor

	" Error:, Warning:, etc
	call matchadd("Error",'\c\v\[?(err(or)?|warn(ing)?)\]?:')
	call matchadd("Special",'\c\v\[?(info|note)\]?:')
	
	" File names (and screw spaces)
	call matchadd("Directory",'\v[^ ]+(\.[^ ]+)+:')
endfunction

command! -nargs=? -complete=file Make call makeawesome#make(<args>)
